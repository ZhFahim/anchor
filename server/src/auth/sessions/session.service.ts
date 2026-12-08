import {
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as crypto from 'crypto';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import type { Prisma } from '../../generated/prisma/client';
import { UserStatus } from '../../generated/prisma/enums';
import { PrismaService } from '../../prisma/prisma.service';
import {
  REFRESH_TOKEN_BYTES,
  REFRESH_TOKEN_REUSE_WINDOW_MS,
  REFRESH_TOKEN_VALIDITY_DAYS,
} from '../constants/auth.constants';

export interface TokenPair {
  access_token: string;
  refresh_token: string;
}

interface LockedUser {
  email: string;
  status: UserStatus;
  sessionVersion: number;
}

const invalidRefreshToken = () =>
  coded(
    new UnauthorizedException('Invalid refresh token'),
    ErrorCode.REFRESH_TOKEN_INVALID,
  );

/** Issuing, refreshing and ending tokens all take the person's row lock. */
@Injectable()
export class SessionService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly jwtService: JwtService,
  ) {}

  async signIn(userId: string) {
    const user = await this.prisma.user.findUnique({
      where: { id: userId },
      select: {
        id: true,
        email: true,
        password: true,
        name: true,
        profileImage: true,
        isAdmin: true,
        status: true,
        createdAt: true,
        updatedAt: true,
      },
    });
    if (!user) {
      throw coded(
        new UnauthorizedException('Invalid credentials'),
        ErrorCode.INVALID_CREDENTIALS,
      );
    }
    if (user.status === UserStatus.pending) {
      throw coded(
        new ForbiddenException(
          'Account pending approval. Please wait for an administrator to approve your account.',
        ),
        ErrorCode.ACCOUNT_PENDING,
      );
    }
    const { password, ...rest } = user;
    const tokens = await this.createTokens(userId);
    return { ...tokens, user: { ...rest, hasPassword: !!password } };
  }

  async createTokens(
    userId: string,
    tx?: Prisma.TransactionClient,
  ): Promise<TokenPair> {
    if (!tx) {
      return this.prisma.$transaction((inner) =>
        this.createTokens(userId, inner),
      );
    }
    const user = await this.lock(tx, userId);
    if (!user) {
      throw coded(
        new UnauthorizedException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }
    return this.sign(tx, userId, user);
  }

  /** The old refresh token keeps working a while longer. */
  async refresh(refreshToken: string): Promise<TokenPair> {
    const owner = await this.prisma.refreshToken.findUnique({
      where: { token: refreshToken },
      select: { userId: true },
    });
    if (!owner) throw invalidRefreshToken();

    const outcome = await this.prisma.$transaction(async (tx) => {
      const user = await this.lock(tx, owner.userId);
      // Read again under the lock: a sign-out everywhere may have deleted it.
      const stored = await tx.refreshToken.findUnique({
        where: { token: refreshToken },
      });
      if (!user || !stored) return { refused: 'invalid' } as const;
      if (stored.expiresAt < new Date()) {
        return { refused: 'expired', id: stored.id } as const;
      }
      if (user.status === UserStatus.pending) {
        return { refused: 'pending' } as const;
      }

      const tokens = await this.sign(tx, owner.userId, user);
      const reuseUntil = new Date(Date.now() + REFRESH_TOKEN_REUSE_WINDOW_MS);
      await tx.refreshToken.updateMany({
        where: { id: stored.id, expiresAt: { gt: reuseUntil } },
        data: { expiresAt: reuseUntil },
      });
      return { refused: null, tokens } as const;
    });

    switch (outcome.refused) {
      case null:
        return outcome.tokens;
      case 'expired':
        // deleteMany: a concurrent refresh may have already consumed the row.
        await this.prisma.refreshToken.deleteMany({
          where: { id: outcome.id },
        });
        throw coded(
          new UnauthorizedException('Refresh token has expired'),
          ErrorCode.REFRESH_TOKEN_EXPIRED,
        );
      case 'pending':
        throw coded(
          new UnauthorizedException('Account pending approval'),
          ErrorCode.ACCOUNT_PENDING,
        );
      default:
        throw invalidRefreshToken();
    }
  }

  /** Says nothing about whether the token existed. */
  async revoke(refreshToken?: string): Promise<void> {
    if (!refreshToken) return;
    await this.prisma.refreshToken
      .deleteMany({ where: { token: refreshToken } })
      .catch(() => undefined);
  }

  /**
   * Signs the person out everywhere. Call it first inside the transaction of
   * the change that asks for it.
   */
  async endAll(tx: Prisma.TransactionClient, userId: string): Promise<void> {
    await tx.user.update({
      where: { id: userId },
      data: { sessionVersion: { increment: 1 } },
    });
    await tx.refreshToken.deleteMany({ where: { userId } });
    await tx.loginChallenge.deleteMany({ where: { userId } });
  }

  private async lock(
    tx: Prisma.TransactionClient,
    userId: string,
  ): Promise<LockedUser | null> {
    const rows = await tx.$queryRaw<LockedUser[]>`
      SELECT "email", "status", "sessionVersion" FROM "User"
      WHERE "id" = ${userId} FOR UPDATE`;
    return rows[0] ?? null;
  }

  private async sign(
    tx: Prisma.TransactionClient,
    userId: string,
    user: LockedUser,
  ): Promise<TokenPair> {
    const accessToken = this.jwtService.sign({
      email: user.email,
      sub: userId,
      sv: user.sessionVersion,
    });
    const refreshToken = crypto
      .randomBytes(REFRESH_TOKEN_BYTES)
      .toString('hex');
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + REFRESH_TOKEN_VALIDITY_DAYS);
    await tx.refreshToken.create({
      data: { token: refreshToken, userId, expiresAt },
    });
    return { access_token: accessToken, refresh_token: refreshToken };
  }
}
