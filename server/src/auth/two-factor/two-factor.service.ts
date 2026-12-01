import * as bcrypt from 'bcrypt';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  HttpException,
  HttpStatus,
  Injectable,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import { PrismaService } from '../../prisma/prisma.service';
import { OidcConfigService } from '../oidc/oidc-config.service';
import {
  ChallengeService,
  challengeExpired,
  type OpenChallenge,
} from './challenge.service';
import { TwoFactorCryptoService } from './two-factor-crypto.service';
import {
  LOCKOUT_MS,
  MAX_FAILED_CODE_ATTEMPTS,
  TOTP_ISSUER,
  TWO_FACTOR_POLICIES,
  TWO_FACTOR_POLICY_SETTING_KEY,
  type TwoFactorPolicy,
} from './two-factor.constants';
import {
  base32Decode,
  base32Encode,
  buildOtpauthUri,
  generateTotpSecret,
  verifyTotp,
} from './totp.util';
import {
  generateRecoveryCodes,
  normalizeRecoveryCode,
} from './recovery-codes.util';
import { revokeSessions } from '../utils/session-revocation';

export interface Capabilities {
  totp: boolean;
}

export interface CodeInput {
  code?: string;
  recoveryCode?: string;
}

const setupNotStarted = () =>
  coded(
    new BadRequestException('Start the setup first'),
    ErrorCode.TWO_FACTOR_SETUP_NOT_STARTED,
  );

const isNotFound = (error: unknown) =>
  typeof error === 'object' &&
  error !== null &&
  (error as { code?: string }).code === 'P2025';

@Injectable()
export class TwoFactorService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly crypto: TwoFactorCryptoService,
    private readonly challenges: ChallengeService,
    private readonly oidcConfig: OidcConfigService,
  ) {}

  // ---- capabilities and policy -------------------------------------------

  async getCapabilities(): Promise<Capabilities> {
    const { disableInternalAuth } = await this.oidcConfig.getPublicConfig();
    if (disableInternalAuth) return { totp: false };
    return { totp: this.crypto.isAvailable };
  }

  /** What an admin picked. */
  async getPolicy(): Promise<TwoFactorPolicy> {
    const row = await this.prisma.settings.findUnique({
      where: { key: TWO_FACTOR_POLICY_SETTING_KEY },
    });
    const value = row?.value as TwoFactorPolicy | undefined;
    return value && TWO_FACTOR_POLICIES.includes(value) ? value : 'optional';
  }

  /** What is enforced: nothing, when the server can't offer a factor. */
  async getEffectivePolicy(): Promise<TwoFactorPolicy> {
    const caps = await this.getCapabilities();
    if (!caps.totp) return 'optional';
    return this.getPolicy();
  }

  async setPolicy(policy: TwoFactorPolicy, actingUserId: string) {
    const caps = await this.getCapabilities();
    if (policy !== 'optional') {
      if (!caps.totp) {
        throw coded(
          new ConflictException('Two-factor is not available on this server'),
          ErrorCode.TWO_FACTOR_UNAVAILABLE,
        );
      }
      const admin = await this.prisma.user.findUnique({
        where: { id: actingUserId },
        select: { password: true, totpEnabledAt: true },
      });
      // An admin who signs in through a provider is outside the policy.
      if (admin?.password && !admin.totpEnabledAt) {
        throw coded(
          new ConflictException('Set up two-factor for your own account first'),
          ErrorCode.TWO_FACTOR_OWN_SETUP_FIRST,
        );
      }
    }
    await this.prisma.settings.upsert({
      where: { key: TWO_FACTOR_POLICY_SETTING_KEY },
      update: { value: policy },
      create: { key: TWO_FACTOR_POLICY_SETTING_KEY, value: policy },
    });
    return this.getAdminSettings();
  }

  async getAdminSettings() {
    const [policy, available, coverage] = await Promise.all([
      this.getPolicy(),
      this.getCapabilities(),
      this.getCoverage(),
    ]);
    return { policy, isLocked: false, available, coverage };
  }

  /** Active people with a password, and how many already have a factor. */
  async getCoverage() {
    const base = { status: 'active' as const, password: { not: null } };
    const [total, covered] = await Promise.all([
      this.prisma.user.count({ where: base }),
      this.prisma.user.count({
        where: { ...base, totpEnabledAt: { not: null } },
      }),
    ]);
    return { covered, total };
  }

  private async policyAppliesTo(user: {
    isAdmin: boolean;
    hasPassword: boolean;
  }): Promise<boolean> {
    if (!user.hasPassword) return false;
    const policy = await this.getEffectivePolicy();
    return policy === 'everyone' || (policy === 'admins' && user.isAdmin);
  }

  // ---- sign-in -----------------------------------------------------------

  /**
   * Called once the password, or the OIDC provider, has vouched for the
   * person. Returns when a plain sign-in may go ahead; otherwise throws the
   * answer that tells the client what's next: a code to enter
   * (TWO_FACTOR_REQUIRED) or a factor to set up (TWO_FACTOR_SETUP_REQUIRED).
   * The admin policy covers accounts with a password, however they sign in.
   */
  async gateForSignIn(userId: string): Promise<void> {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { isAdmin: true, password: true, totpEnabledAt: true },
    });

    if (user.totpEnabledAt) {
      if (!this.crypto.isAvailable) {
        // Letting the password through here would silently drop the factor.
        throw coded(
          new ServiceUnavailableException(
            'Two-factor is on for this account, but TOTP_ENCRYPTION_KEY is missing on the server.',
          ),
          ErrorCode.TWO_FACTOR_KEY_MISSING,
        );
      }
      const challenge = await this.challenges.create('login_2fa', { userId });
      throw coded(
        new UnauthorizedException({
          statusCode: 401,
          message: 'Two-factor code required',
          error: 'Unauthorized',
          twoFactorRequired: true,
          challenge,
        }),
        ErrorCode.TWO_FACTOR_REQUIRED,
      );
    }

    const applies = await this.policyAppliesTo({
      isAdmin: user.isAdmin,
      hasPassword: !!user.password,
    });
    if (!applies) return;
    throw await this.setupRequired(userId);
  }

  /** The 403 that sends a person into the enrollment gate. */
  async setupRequired(userId: string): Promise<ForbiddenException> {
    return coded(
      new ForbiddenException(await this.enrollmentGate(userId)),
      ErrorCode.TWO_FACTOR_SETUP_REQUIRED,
    );
  }

  async enrollmentGate(userId: string) {
    const caps = await this.getCapabilities();
    const challenge = await this.challenges.create('enroll', { userId });
    return {
      statusCode: 403,
      message: 'Two-factor setup required',
      error: 'Forbidden',
      twoFactorSetupRequired: true,
      challenge,
      methods: { totp: caps.totp },
    };
  }

  /** Register: does a brand-new account have to enroll before it gets in? */
  async mustEnrollNewUser(user: { isAdmin: boolean; password: boolean }) {
    return this.policyAppliesTo({
      isAdmin: user.isAdmin,
      hasPassword: user.password,
    });
  }

  /** Step two of a password sign-in. Returns the user to sign in. */
  async completeLoginChallenge(
    token: string,
    input: CodeInput,
  ): Promise<string> {
    const challenge = await this.challenges.find(token, 'login_2fa');
    const userId = challenge.userId!;
    try {
      await this.verifySecondFactor(userId, input);
    } catch (error) {
      if (error instanceof UnauthorizedException) {
        await this.challenges.recordFailure(challenge);
      }
      throw error;
    }
    if (!(await this.challenges.consume(challenge.id))) {
      throw challengeExpired();
    }
    return userId;
  }

  async userForEnrollment(token: string): Promise<{
    challenge: OpenChallenge;
    userId: string;
  }> {
    const challenge = await this.challenges.find(token, 'enroll');
    const userId = challenge.userId!;
    // A second challenge handed out before the first enrollment finished must
    // not become a way around the factor that exists by now.
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { totpEnabledAt: true },
    });
    if (!user || user.totpEnabledAt) {
      await this.challenges.deleteForUser(userId, ['enroll']);
      throw challengeExpired();
    }
    return { challenge, userId };
  }

  /** Enrollment is done: this challenge and every sibling are used up. */
  async consumeEnrollment(userId: string, challengeId: string) {
    const consumed = await this.challenges.consume(challengeId);
    await this.challenges.deleteForUser(userId, ['enroll']);
    return consumed;
  }

  // ---- status ------------------------------------------------------------

  async getStatus(userId: string) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: {
        isAdmin: true,
        password: true,
        totpEnabledAt: true,
        totpLastUsedAt: true,
        _count: { select: { recoveryCodes: { where: { usedAt: null } } } },
      },
    });
    const [available, policy] = await Promise.all([
      this.getCapabilities(),
      this.getEffectivePolicy(),
    ]);
    const applies =
      !!user.password &&
      (policy === 'everyone' || (policy === 'admins' && user.isAdmin));
    return {
      available,
      policy,
      required: applies && !user.totpEnabledAt,
      totp: {
        enabled: !!user.totpEnabledAt,
        enabledAt: user.totpEnabledAt,
        lastUsedAt: user.totpLastUsedAt,
        recoveryCodesRemaining: user._count.recoveryCodes,
      },
    };
  }

  // ---- enrollment --------------------------------------------------------

  /**
   * Settings: starts (or restarts) an authenticator. A session alone isn't
   * enough, or a stolen one could put its own authenticator on the account:
   * the password is checked first, then the current code when one is on.
   * Nothing counts until enable().
   */
  async setupTotp(
    userId: string,
    current: CodeInput & { password?: string } = {},
  ) {
    await this.assertTotpUsable(userId);
    // Before the code, so a wrong password doesn't spend a code attempt.
    await this.assertPassword(userId, current.password);
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { totpEnabledAt: true },
    });
    if (user.totpEnabledAt) {
      if (!current.code && !current.recoveryCode) {
        throw coded(
          new ForbiddenException('Current code required'),
          ErrorCode.TWO_FACTOR_CODE_MISSING,
        );
      }
      await this.verifyForSession(userId, current);
    }
    return this.startTotp(userId);
  }

  /**
   * Enrollment gate: the enroll challenge stands in for the password. It is
   * handed out only by a sign-in that has just checked the password or the
   * provider, carries no session, and stops working once a factor is on.
   */
  async setupTotpForEnrollment(userId: string) {
    await this.assertTotpUsable(userId);
    return this.startTotp(userId);
  }

  private async startTotp(userId: string) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { email: true },
    });
    const secret = base32Encode(generateTotpSecret());
    await this.prisma.user.update({
      where: { id: userId },
      data: { totpPendingSecretEnc: this.crypto.encrypt(secret) },
    });
    return {
      secret,
      otpauthUri: buildOtpauthUri({
        secret,
        account: user.email,
        issuer: TOTP_ISSUER,
      }),
    };
  }

  /**
   * Turns the pending authenticator on. Every other session is signed out;
   * the caller hands the person a fresh token pair.
   */
  async enableTotp(userId: string, code: string): Promise<string[]> {
    await this.assertTotpUsable(userId);
    await this.reserveAttempt(userId);
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { totpPendingSecretEnc: true },
    });
    if (!user.totpPendingSecretEnc) {
      throw setupNotStarted();
    }
    const secret = base32Decode(this.crypto.decrypt(user.totpPendingSecretEnc));
    const step = verifyTotp(secret, code);
    if (step === null) {
      throw coded(
        new BadRequestException('Invalid code'),
        ErrorCode.TWO_FACTOR_CODE_INVALID,
      );
    }

    const codes = generateRecoveryCodes();
    const now = new Date();
    await this.prisma.$transaction(async (tx) => {
      // Only one of several simultaneous requests gets to claim the secret.
      // First, so its row lock orders it against refreshes (revokeSessions).
      const claimed = await tx.user.updateMany({
        where: { id: userId, totpPendingSecretEnc: user.totpPendingSecretEnc },
        data: {
          totpSecretEnc: user.totpPendingSecretEnc,
          totpPendingSecretEnc: null,
          totpEnabledAt: now,
          totpLastStep: step,
          totpLastUsedAt: now,
          ...revokeSessions(now),
        },
      });
      if (claimed.count !== 1) {
        throw setupNotStarted();
      }
      await tx.recoveryCode.deleteMany({ where: { userId } });
      await tx.recoveryCode.createMany({
        data: codes.map((value) => ({
          userId,
          codeHash: this.crypto.mac(normalizeRecoveryCode(value)!),
        })),
      });
      await tx.refreshToken.deleteMany({ where: { userId } });
    });
    await this.resetAttempts(userId);
    return codes;
  }

  async disableTotp(
    userId: string,
    input: CodeInput & { password: string },
  ): Promise<void> {
    await this.assertPassword(userId, input.password);
    await this.verifyForSession(userId, input);
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { isAdmin: true },
    });
    if (
      await this.policyAppliesTo({ isAdmin: user.isAdmin, hasPassword: true })
    ) {
      throw coded(
        new ForbiddenException('Two-factor is required by your admin'),
        ErrorCode.TWO_FACTOR_REQUIRED_BY_ADMIN,
      );
    }
    await this.prisma.$transaction([
      this.prisma.user.update({
        where: { id: userId },
        data: {
          totpSecretEnc: null,
          totpPendingSecretEnc: null,
          totpEnabledAt: null,
          totpLastStep: null,
          totpLastUsedAt: null,
        },
      }),
      this.prisma.recoveryCode.deleteMany({ where: { userId } }),
    ]);
  }

  async regenerateRecoveryCodes(
    userId: string,
    input: { password: string; code: string },
  ): Promise<string[]> {
    await this.assertPassword(userId, input.password);
    await this.verifyForSession(userId, { code: input.code });
    const codes = generateRecoveryCodes();
    await this.prisma.$transaction([
      this.prisma.recoveryCode.deleteMany({ where: { userId } }),
      this.prisma.recoveryCode.createMany({
        data: codes.map((value) => ({
          userId,
          codeHash: this.crypto.mac(normalizeRecoveryCode(value)!),
        })),
      }),
    ]);
    return codes;
  }

  /**
   * Admin: wipes the second factors and signs the person out everywhere,
   * the API token included: whoever the reset is for gets a new one.
   */
  async resetUser(userId: string): Promise<void> {
    await this.prisma.$transaction([
      // First, so its row lock orders it against refreshes (revokeSessions).
      this.prisma.user.update({
        where: { id: userId },
        data: {
          totpSecretEnc: null,
          totpPendingSecretEnc: null,
          totpEnabledAt: null,
          totpLastStep: null,
          totpLastUsedAt: null,
          twoFactorFailedAttempts: 0,
          twoFactorLockedUntil: null,
          apiToken: null,
          ...revokeSessions(),
        },
      }),
      this.prisma.recoveryCode.deleteMany({ where: { userId } }),
      this.prisma.loginChallenge.deleteMany({ where: { userId } }),
      this.prisma.refreshToken.deleteMany({ where: { userId } }),
    ]);
  }

  // ---- checking codes ----------------------------------------------------

  /**
   * Checks a TOTP or recovery code, with the shared lockout. Throws 401
   * "Invalid code" or 429.
   */
  async verifySecondFactor(userId: string, input: CodeInput): Promise<void> {
    if (!!input.code === !!input.recoveryCode) {
      throw coded(
        new BadRequestException('Send either a code or a recovery code'),
        ErrorCode.TWO_FACTOR_CODE_MISSING,
      );
    }
    await this.reserveAttempt(userId);

    const ok = input.code
      ? await this.claimTotp(userId, input.code)
      : await this.claimRecoveryCode(userId, input.recoveryCode!);
    if (!ok) {
      throw coded(
        new UnauthorizedException('Invalid code'),
        input.code
          ? ErrorCode.TWO_FACTOR_CODE_INVALID
          : ErrorCode.TWO_FACTOR_RECOVERY_CODE_INVALID,
      );
    }
    await this.resetAttempts(userId);
  }

  /**
   * Same check for requests that already carry a session. A wrong code is a
   * 400 there: a 401 would make clients think the session itself has expired.
   */
  private async verifyForSession(
    userId: string,
    input: CodeInput,
  ): Promise<void> {
    try {
      await this.verifySecondFactor(userId, input);
    } catch (error) {
      if (error instanceof UnauthorizedException) {
        throw coded(
          new BadRequestException('Invalid code'),
          input.code
            ? ErrorCode.TWO_FACTOR_CODE_INVALID
            : ErrorCode.TWO_FACTOR_RECOVERY_CODE_INVALID,
        );
      }
      throw error;
    }
  }

  private async claimTotp(userId: string, code: string): Promise<boolean> {
    if (!this.crypto.isAvailable) return false;
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { totpSecretEnc: true, totpLastStep: true },
    });
    if (!user?.totpSecretEnc) return false;
    const step = verifyTotp(
      base32Decode(this.crypto.decrypt(user.totpSecretEnc)),
      code,
      { lastStep: user.totpLastStep },
    );
    if (step === null) return false;
    // The step is claimed in the database, so a code can't win two requests.
    const { count } = await this.prisma.user.updateMany({
      where: {
        id: userId,
        OR: [{ totpLastStep: null }, { totpLastStep: { lt: step } }],
      },
      data: { totpLastStep: step, totpLastUsedAt: new Date() },
    });
    return count === 1;
  }

  private async claimRecoveryCode(
    userId: string,
    input: string,
  ): Promise<boolean> {
    const normalized = normalizeRecoveryCode(input);
    if (!normalized || !this.crypto.isAvailable) return false;
    const { count } = await this.prisma.recoveryCode.updateMany({
      where: {
        userId,
        codeHash: this.crypto.mac(normalized),
        usedAt: null,
      },
      data: { usedAt: new Date() },
    });
    return count === 1;
  }

  /**
   * Spends one of the five tries before the code is looked at, so parallel
   * guesses can't all slip past a lockout that hasn't been written yet.
   */
  private async reserveAttempt(userId: string): Promise<void> {
    const now = new Date();
    await this.prisma.user.updateMany({
      where: { id: userId, twoFactorLockedUntil: { lte: now } },
      data: { twoFactorFailedAttempts: 0, twoFactorLockedUntil: null },
    });
    let attempts: number;
    try {
      const row = await this.prisma.user.update({
        where: {
          id: userId,
          twoFactorLockedUntil: null,
          twoFactorFailedAttempts: { lt: MAX_FAILED_CODE_ATTEMPTS },
        },
        data: { twoFactorFailedAttempts: { increment: 1 } },
        select: { twoFactorFailedAttempts: true },
      });
      attempts = row.twoFactorFailedAttempts;
    } catch (error) {
      if (isNotFound(error)) throw await this.lockedOut(userId);
      throw error;
    }
    if (attempts >= MAX_FAILED_CODE_ATTEMPTS) {
      await this.prisma.user.updateMany({
        where: { id: userId, twoFactorLockedUntil: null },
        data: { twoFactorLockedUntil: new Date(Date.now() + LOCKOUT_MS) },
      });
    }
  }

  private resetAttempts(userId: string) {
    return this.prisma.user.updateMany({
      where: { id: userId },
      data: { twoFactorFailedAttempts: 0, twoFactorLockedUntil: null },
    });
  }

  private async lockedOut(userId: string): Promise<HttpException> {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { twoFactorLockedUntil: true },
    });
    const until =
      user?.twoFactorLockedUntil?.getTime() ?? Date.now() + LOCKOUT_MS;
    const retryAfterSeconds = Math.max(
      1,
      Math.ceil((until - Date.now()) / 1000),
    );
    return coded(
      new HttpException(
        {
          statusCode: 429,
          message: 'Too many attempts. Try again later.',
          error: 'Too Many Requests',
        },
        HttpStatus.TOO_MANY_REQUESTS,
      ),
      ErrorCode.TWO_FACTOR_LOCKED,
      { retryAfterSeconds },
    );
  }

  private async assertPassword(userId: string, password: string | undefined) {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { password: true },
    });
    if (
      !password ||
      !user.password ||
      !(await bcrypt.compare(password, user.password))
    ) {
      throw coded(
        new ForbiddenException('Current password is incorrect'),
        ErrorCode.CURRENT_PASSWORD_INCORRECT,
      );
    }
  }

  private async assertTotpUsable(userId: string) {
    const caps = await this.getCapabilities();
    if (!caps.totp) {
      throw coded(
        new BadRequestException(
          'Authenticator apps are not available on this server',
        ),
        ErrorCode.TWO_FACTOR_UNAVAILABLE,
      );
    }
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { password: true },
    });
    if (!user.password) {
      throw coded(
        new BadRequestException(
          'Two-factor is only for accounts that sign in with a password',
        ),
        ErrorCode.TWO_FACTOR_PASSWORD_ACCOUNTS_ONLY,
      );
    }
  }
}
