import * as bcrypt from 'bcrypt';
import {
  BadRequestException,
  ForbiddenException,
  Injectable,
} from '@nestjs/common';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import type { Prisma } from '../../generated/prisma/client';
import { PrismaService } from '../../prisma/prisma.service';
import { SessionService } from '../sessions/session.service';
import {
  generateRecoveryCodes,
  normalizeRecoveryCode,
} from './recovery-codes.util';
import {
  base32Decode,
  base32Encode,
  buildOtpauthUri,
  generateTotpSecret,
  verifyTotp,
} from './totp.util';
import {
  TwoFactorCodeService,
  type CodeInput,
} from './two-factor-code.service';
import { TwoFactorCryptoService } from './two-factor-crypto.service';
import { TwoFactorPolicyService } from './two-factor-policy.service';
import { TOTP_ISSUER } from './two-factor.constants';
import { setupNotStarted, totpUnavailable } from './two-factor.errors';

@Injectable()
export class TotpService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly crypto: TwoFactorCryptoService,
    private readonly policy: TwoFactorPolicyService,
    private readonly codes: TwoFactorCodeService,
    private readonly sessions: SessionService,
  ) {}

  async setup(userId: string, current: CodeInput & { password?: string }) {
    await this.assertUsable(userId);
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
      await this.codes.verifyInSession(userId, current);
    }
    return this.start(userId);
  }

  async setupForEnrollment(userId: string) {
    await this.assertUsable(userId);
    return this.start(userId);
  }

  /** Signs the person out everywhere; the caller hands this device new tokens. */
  async enable(userId: string, code: string): Promise<string[]> {
    await this.assertUsable(userId);
    const { totpPendingSecretEnc: pending } =
      await this.prisma.user.findUniqueOrThrow({
        where: { id: userId },
        select: { totpPendingSecretEnc: true },
      });
    const secret = pending && this.crypto.decryptOrNull(pending);
    if (!secret) throw setupNotStarted();

    const step = await this.codes.attempt(userId, () =>
      Promise.resolve(verifyTotp(base32Decode(secret), code)),
    );
    if (step === null) {
      throw coded(
        new BadRequestException('Invalid code'),
        ErrorCode.TWO_FACTOR_CODE_INVALID,
      );
    }

    const codes = generateRecoveryCodes();
    const now = new Date();
    await this.prisma.$transaction(async (tx) => {
      await this.sessions.endAll(tx, userId);
      // Of two requests at once, only one gets to claim the secret.
      const claimed = await tx.user.updateMany({
        where: { id: userId, totpPendingSecretEnc: pending },
        data: {
          totpSecretEnc: pending,
          totpPendingSecretEnc: null,
          totpEnabledAt: now,
          totpLastStep: step,
          totpLastUsedAt: now,
        },
      });
      if (claimed.count !== 1) throw setupNotStarted();
      await this.replaceRecoveryCodes(tx, userId, codes);
    });
    return codes;
  }

  async disable(
    userId: string,
    input: CodeInput & { password: string },
  ): Promise<void> {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: { isAdmin: true },
    });
    if (
      await this.policy.appliesTo({ isAdmin: user.isAdmin, hasPassword: true })
    ) {
      throw coded(
        new ForbiddenException('Two-factor is required by your admin'),
        ErrorCode.TWO_FACTOR_REQUIRED_BY_ADMIN,
      );
    }
    await this.assertPassword(userId, input.password);
    await this.codes.verifyInSession(userId, input);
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

  /** New codes need the authenticator itself, not one of the old codes. */
  async regenerateRecoveryCodes(
    userId: string,
    input: { password: string; code: string },
  ): Promise<string[]> {
    await this.assertPassword(userId, input.password);
    await this.codes.verifyInSession(userId, { code: input.code });
    const codes = generateRecoveryCodes();
    await this.prisma.$transaction((tx) =>
      this.replaceRecoveryCodes(tx, userId, codes),
    );
    return codes;
  }

  private async start(userId: string) {
    const { email } = await this.prisma.user.findUniqueOrThrow({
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
        account: email,
        issuer: TOTP_ISSUER,
      }),
    };
  }

  private async replaceRecoveryCodes(
    tx: Prisma.TransactionClient,
    userId: string,
    codes: string[],
  ) {
    await tx.recoveryCode.deleteMany({ where: { userId } });
    await tx.recoveryCode.createMany({
      data: codes.map((value) => ({
        userId,
        codeHash: this.crypto.mac(normalizeRecoveryCode(value)!),
      })),
    });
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

  private async assertUsable(userId: string) {
    const { totp } = await this.policy.capabilities();
    if (!totp) throw totpUnavailable();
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
