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

/** The provider sign-in behind a session. */
export interface ProviderSession {
  /** The provider's `sid`, when its ID token has one. */
  sid?: string;
  idToken?: string;
}

/** Which provider sessions ended, as a back-channel logout names them. */
export interface ProviderSignOut {
  sid?: string;
  userId?: string;
}

interface SessionKeys {
  sessionId: string;
  providerSid: string | null;
  providerIdToken: string | null;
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

  async signIn(userId: string, provider?: ProviderSession) {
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
    const tokens = await this.createTokens(userId, provider);
    return { ...tokens, user: { ...rest, hasPassword: !!password } };
  }

  async createTokens(
    userId: string,
    provider?: ProviderSession,
  ): Promise<TokenPair> {
    return this.prisma.$transaction(async (tx) => {
      const user = await this.lock(tx, userId);
      if (!user) {
        throw coded(
          new UnauthorizedException('User not found'),
          ErrorCode.USER_NOT_FOUND,
        );
      }
      return this.sign(tx, userId, user, {
        sessionId: crypto.randomUUID(),
        providerSid: provider?.sid ?? null,
        providerIdToken: provider?.idToken ?? null,
      });
    });
  }

  /** The provider sign-in behind a session, to carry into a new one. */
  async providerOf(sessionId?: string): Promise<ProviderSession | undefined> {
    if (!sessionId) return undefined;
    const row = await this.prisma.refreshToken.findFirst({
      where: { sessionId },
      select: { providerSid: true, providerIdToken: true },
    });
    if (!row?.providerIdToken) return undefined;
    return {
      sid: row.providerSid ?? undefined,
      idToken: row.providerIdToken,
    };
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

      const tokens = await this.sign(tx, owner.userId, user, stored);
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

  /**
   * Ends the session the token belongs to, every token of it. Returns the
   * provider sign-in behind it; says nothing about whether the token existed.
   */
  async revoke(refreshToken?: string): Promise<ProviderSession | undefined> {
    if (!refreshToken) return undefined;
    const stored = await this.prisma.refreshToken.findUnique({
      where: { token: refreshToken },
      select: { sessionId: true, providerSid: true, providerIdToken: true },
    });
    if (!stored) return undefined;
    await this.prisma.refreshToken.deleteMany({
      where: { sessionId: stored.sessionId },
    });
    if (!stored.providerIdToken) return undefined;
    return {
      sid: stored.providerSid ?? undefined,
      idToken: stored.providerIdToken,
    };
  }

  /**
   * Ends the sessions a provider sign-out covers: those of its `sid`, or
   * every provider session of the person when it names only them. Returns
   * the people whose sessions ended.
   */
  async endProviderSessions(signOut: ProviderSignOut): Promise<string[]> {
    if (!signOut.sid && !signOut.userId) return [];
    const where: Prisma.RefreshTokenWhereInput = signOut.sid
      ? { providerSid: signOut.sid }
      : { providerIdToken: { not: null } };
    if (signOut.userId) where.userId = signOut.userId;

    const ended = await this.prisma.refreshToken.findMany({
      where,
      select: { userId: true },
      distinct: ['userId'],
    });
    if (ended.length === 0) return [];
    await this.prisma.refreshToken.deleteMany({ where });
    return ended.map((row) => row.userId);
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
    // Connected AI apps go too.
    await tx.oAuthGrant.deleteMany({ where: { userId } });
    await tx.oAuthCode.deleteMany({ where: { userId } });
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
    session: SessionKeys,
  ): Promise<TokenPair> {
    const accessToken = this.jwtService.sign({
      email: user.email,
      sub: userId,
      sv: user.sessionVersion,
      sid: session.sessionId,
    });
    const refreshToken = crypto
      .randomBytes(REFRESH_TOKEN_BYTES)
      .toString('hex');
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + REFRESH_TOKEN_VALIDITY_DAYS);
    await tx.refreshToken.create({
      data: {
        token: refreshToken,
        userId,
        expiresAt,
        sessionId: session.sessionId,
        providerSid: session.providerSid,
        providerIdToken: session.providerIdToken,
      },
    });
    return { access_token: accessToken, refresh_token: refreshToken };
  }
}
