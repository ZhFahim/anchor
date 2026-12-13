import {
  BadRequestException,
  HttpException,
  HttpStatus,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import { PrismaService } from '../../prisma/prisma.service';
import { normalizeRecoveryCode } from './recovery-codes.util';
import { TwoFactorCryptoService } from './two-factor-crypto.service';
import { keyUnusable } from './two-factor.errors';
import { LOCKOUT_MS, MAX_FAILED_CODE_ATTEMPTS } from './two-factor.constants';
import { base32Decode, verifyTotp } from './totp.util';

/** Exactly one of the two. */
export interface CodeInput {
  code?: string;
  recoveryCode?: string;
}

const isNotFound = (error: unknown) =>
  typeof error === 'object' &&
  error !== null &&
  (error as { code?: string }).code === 'P2025';

const wrongCode = (input: CodeInput) =>
  input.code
    ? ErrorCode.TWO_FACTOR_CODE_INVALID
    : ErrorCode.TWO_FACTOR_RECOVERY_CODE_INVALID;

/** Every code check counts against one lockout per person. */
@Injectable()
export class TwoFactorCodeService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly crypto: TwoFactorCryptoService,
  ) {}

  /** Throws 401 for a wrong code and 429 once locked. */
  async verify(userId: string, input: CodeInput): Promise<void> {
    if (!!input.code === !!input.recoveryCode) {
      throw coded(
        new BadRequestException('Send either a code or a recovery code'),
        ErrorCode.TWO_FACTOR_CODE_MISSING,
      );
    }
    const totp = input.code ? await this.readTotp(userId) : null;
    const claimed = await this.attempt(userId, async () => {
      const isRight = input.code
        ? await this.claimTotp(userId, totp, input.code)
        : await this.claimRecoveryCode(userId, input.recoveryCode!);
      return isRight || null;
    });
    if (!claimed) {
      throw coded(new UnauthorizedException('Invalid code'), wrongCode(input));
    }
  }

  /**
   * The same check for calls made with a session, where a wrong code is a
   * 400: clients read a 401 as a session that has ended.
   */
  async verifyInSession(userId: string, input: CodeInput): Promise<void> {
    try {
      await this.verify(userId, input);
    } catch (error) {
      if (error instanceof UnauthorizedException) {
        throw coded(new BadRequestException('Invalid code'), wrongCode(input));
      }
      throw error;
    }
  }

  /**
   * Runs one check against the lockout and returns what it found, or null
   * for a wrong code. A try is spent before the check, so parallel guesses
   * can't all get past a lock that isn't written yet. Throws 429 once locked,
   * also when this very try sets the lock.
   */
  async attempt<T>(
    userId: string,
    check: () => Promise<T | null>,
  ): Promise<T | null> {
    const isLastTry = await this.reserveAttempt(userId);
    const found = await check();
    if (found !== null) {
      await this.prisma.user.update({
        where: { id: userId },
        data: { twoFactorFailedAttempts: 0, twoFactorLockedUntil: null },
      });
      return found;
    }
    if (isLastTry) throw await this.lockedOut(userId);
    return null;
  }

  private async reserveAttempt(userId: string): Promise<boolean> {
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
    if (attempts < MAX_FAILED_CODE_ATTEMPTS) return false;
    await this.prisma.user.updateMany({
      where: { id: userId, twoFactorLockedUntil: null },
      data: { twoFactorLockedUntil: new Date(Date.now() + LOCKOUT_MS) },
    });
    return true;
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

  /** Null when no authenticator is on; 503 when the key can't read it. */
  private async readTotp(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: { totpSecretEnc: true, totpLastStep: true },
    });
    if (!user?.totpSecretEnc) return null;
    const secret = this.crypto.decryptOrNull(user.totpSecretEnc);
    if (secret === null) throw keyUnusable();
    return { secret: base32Decode(secret), lastStep: user.totpLastStep };
  }

  /** The time step is claimed in the database, so one code can't win twice. */
  private async claimTotp(
    userId: string,
    totp: { secret: Buffer; lastStep: number | null } | null,
    code: string,
  ): Promise<boolean> {
    if (!totp) return false;
    const step = verifyTotp(totp.secret, code, { lastStep: totp.lastStep });
    if (step === null) return false;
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
      where: { userId, codeHash: this.crypto.mac(normalized), usedAt: null },
      data: { usedAt: new Date() },
    });
    return count === 1;
  }
}
