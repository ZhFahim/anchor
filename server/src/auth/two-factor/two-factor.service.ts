import {
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import { PrismaService } from '../../prisma/prisma.service';
import {
  SessionService,
  type ProviderSession,
} from '../sessions/session.service';
import { ChallengeService, type OpenChallenge } from './challenge.service';
import {
  TwoFactorCodeService,
  type CodeInput,
} from './two-factor-code.service';
import { TwoFactorCryptoService } from './two-factor-crypto.service';
import { TwoFactorPolicyService } from './two-factor-policy.service';
import { challengeExpired, keyUnusable } from './two-factor.errors';

@Injectable()
export class TwoFactorService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly crypto: TwoFactorCryptoService,
    private readonly challenges: ChallengeService,
    private readonly policy: TwoFactorPolicyService,
    private readonly codes: TwoFactorCodeService,
    private readonly sessions: SessionService,
  ) {}

  /**
   * Returns when the sign-in may finish; otherwise throws 401
   * TWO_FACTOR_REQUIRED or 403 TWO_FACTOR_SETUP_REQUIRED with a challenge.
   */
  async gateSignIn(userId: string, provider?: ProviderSession): Promise<void> {
    const user = await this.prisma.user.findUniqueOrThrow({
      where: { id: userId },
      select: {
        isAdmin: true,
        password: true,
        totpEnabledAt: true,
        totpSecretEnc: true,
      },
    });

    if (user.totpEnabledAt) {
      // Refused, not skipped, when the key can't read the secret.
      if (
        !user.totpSecretEnc ||
        this.crypto.decryptOrNull(user.totpSecretEnc) === null
      ) {
        throw keyUnusable();
      }
      const challenge = await this.challenges.create(
        'login_2fa',
        userId,
        provider,
      );
      throw coded(
        new UnauthorizedException({
          statusCode: 401,
          message: 'Two-factor code required',
          error: 'Unauthorized',
          challenge,
        }),
        ErrorCode.TWO_FACTOR_REQUIRED,
      );
    }

    if (
      await this.policy.appliesTo({
        isAdmin: user.isAdmin,
        hasPassword: !!user.password,
      })
    ) {
      throw coded(
        new ForbiddenException({
          statusCode: 403,
          message: 'Two-factor setup required',
          error: 'Forbidden',
          ...(await this.enrollment(userId, provider)),
        }),
        ErrorCode.TWO_FACTOR_SETUP_REQUIRED,
      );
    }
  }

  async enrollment(userId: string, provider?: ProviderSession) {
    const [challenge, methods] = await Promise.all([
      this.challenges.create('enroll', userId, provider),
      this.policy.capabilities(),
    ]);
    return { challenge, methods };
  }

  mustEnrollOnSignUp(user: { isAdmin: boolean }) {
    return this.policy.appliesTo({ isAdmin: user.isAdmin, hasPassword: true });
  }

  /**
   * Returns who signed in, and the provider sign-in that started it.
   */
  async completeSignIn(
    token: string,
    input: CodeInput,
  ): Promise<OpenChallenge> {
    const challenge = await this.challenges.find(token, 'login_2fa');
    await this.codes.verify(challenge.userId, input);
    if (!(await this.challenges.consume(challenge.id))) {
      throw challengeExpired();
    }
    return challenge;
  }

  /**
   * The person an enroll challenge belongs to, while they have no
   * authenticator on.
   */
  async enrollingUser(token: string): Promise<OpenChallenge> {
    const challenge = await this.challenges.find(token, 'enroll');
    const user = await this.prisma.user.findUnique({
      where: { id: challenge.userId },
      select: { totpEnabledAt: true },
    });
    if (!user || user.totpEnabledAt) {
      await this.challenges.deleteForUser(challenge.userId, 'enroll');
      throw challengeExpired();
    }
    return challenge;
  }

  async status(userId: string) {
    const [user, available, policy] = await Promise.all([
      this.prisma.user.findUniqueOrThrow({
        where: { id: userId },
        select: {
          isAdmin: true,
          password: true,
          totpEnabledAt: true,
          totpLastUsedAt: true,
          _count: { select: { recoveryCodes: { where: { usedAt: null } } } },
        },
      }),
      this.policy.capabilities(),
      this.policy.effective(),
    ]);
    const applies =
      !!user.password &&
      (policy === 'everyone' || (policy === 'admins' && user.isAdmin));
    return {
      available,
      policy,
      required: applies && !user.totpEnabledAt,
      canTurnOff: !applies,
      totp: {
        enabled: !!user.totpEnabledAt,
        enabledAt: user.totpEnabledAt,
        lastUsedAt: user.totpLastUsedAt,
        recoveryCodesRemaining: user._count.recoveryCodes,
      },
    };
  }

  async reset(userId: string): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await this.sessions.endAll(tx, userId);
      await tx.user.update({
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
        },
      });
      await tx.recoveryCode.deleteMany({ where: { userId } });
    });
  }
}
