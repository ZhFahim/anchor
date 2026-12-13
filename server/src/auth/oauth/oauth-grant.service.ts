import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../generated/prisma/client';
import { TokenAccess, UserStatus } from '../../generated/prisma/enums';
import { PrismaService } from '../../prisma/prisma.service';
import {
  OAUTH_ACCESS_TOKEN_PREFIX,
  OAUTH_ACCESS_TOKEN_TTL_SECONDS,
  OAUTH_LAST_USED_STEP_MS,
  OAUTH_REFRESH_RETRY_WINDOW_MS,
  OAUTH_REFRESH_TOKEN_PREFIX,
  OAUTH_REFRESH_TOKEN_VALIDITY_DAYS,
  scopeOf,
} from './oauth.constants';
import { hashSecret, randomSecret } from './oauth-secrets.util';

export interface OAuthTokens {
  access_token: string;
  token_type: 'Bearer';
  expires_in: number;
  refresh_token: string;
  scope: string;
}

export interface GrantHolder {
  userId: string;
  access: TokenAccess;
}

interface FreshTokens {
  tokens: OAuthTokens;
  data: {
    accessTokenHash: string;
    accessExpiresAt: Date;
    refreshTokenHash: string;
    refreshExpiresAt: Date;
  };
}

function freshTokens(access: TokenAccess): FreshTokens {
  const accessToken = randomSecret(OAUTH_ACCESS_TOKEN_PREFIX);
  const refreshToken = randomSecret(OAUTH_REFRESH_TOKEN_PREFIX);
  const refreshExpiresAt = new Date();
  refreshExpiresAt.setDate(
    refreshExpiresAt.getDate() + OAUTH_REFRESH_TOKEN_VALIDITY_DAYS,
  );
  return {
    tokens: {
      access_token: accessToken,
      token_type: 'Bearer',
      expires_in: OAUTH_ACCESS_TOKEN_TTL_SECONDS,
      refresh_token: refreshToken,
      scope: scopeOf(access),
    },
    data: {
      accessTokenHash: hashSecret(accessToken),
      accessExpiresAt: new Date(
        Date.now() + OAUTH_ACCESS_TOKEN_TTL_SECONDS * 1000,
      ),
      refreshTokenHash: hashSecret(refreshToken),
      refreshExpiresAt,
    },
  };
}

/**
 * A grant is one person's permission for one app. Its tokens are stored as
 * hashes and replaced in place on every refresh, so removing the row ends the
 * app's access at once.
 */
@Injectable()
export class OAuthGrantService {
  constructor(private readonly prisma: PrismaService) {}

  static isAccessToken(token: string): boolean {
    return token.startsWith(OAUTH_ACCESS_TOKEN_PREFIX);
  }

  async create(
    tx: Prisma.TransactionClient,
    grant: { userId: string; clientId: string; access: TokenAccess },
  ): Promise<OAuthTokens> {
    const { tokens, data } = freshTokens(grant.access);
    await tx.oAuthGrant.create({ data: { ...grant, ...data } });
    return tokens;
  }

  /** New tokens for a refresh token, or null when it is not good any more. */
  async refresh(
    clientId: string,
    refreshToken: string,
  ): Promise<OAuthTokens | null> {
    const hash = hashSecret(refreshToken);
    const now = new Date();
    const grant = await this.prisma.oAuthGrant.findFirst({
      where: {
        clientId,
        OR: [
          { refreshTokenHash: hash },
          { previousRefreshTokenHash: hash, previousRefreshUntil: { gt: now } },
        ],
      },
      include: { user: { select: { status: true } } },
    });
    if (!grant) {
      // An older refresh token coming back may be a stolen one, so the
      // connection ends for whoever holds the newer tokens too.
      await this.prisma.oAuthGrant.deleteMany({
        where: { clientId, previousRefreshTokenHash: hash },
      });
      return null;
    }
    if (
      grant.refreshExpiresAt <= now ||
      grant.user.status !== UserStatus.active
    ) {
      await this.prisma.oAuthGrant.deleteMany({ where: { id: grant.id } });
      return null;
    }

    const { tokens, data } = freshTokens(grant.access);
    const isRetry = grant.refreshTokenHash !== hash;
    // Matching on the current hash lets only one of two racing refreshes win.
    const { count } = await this.prisma.oAuthGrant.updateMany({
      where: { id: grant.id, refreshTokenHash: grant.refreshTokenHash },
      data: {
        ...data,
        ...(isRetry
          ? {}
          : {
              previousRefreshTokenHash: hash,
              previousRefreshUntil: new Date(
                now.getTime() + OAUTH_REFRESH_RETRY_WINDOW_MS,
              ),
            }),
        lastUsedAt: now,
      },
    });
    return count === 1 ? tokens : null;
  }

  /** Who an access token speaks for, or null. */
  async resolve(accessToken: string): Promise<GrantHolder | null> {
    const grant = await this.prisma.oAuthGrant.findUnique({
      where: { accessTokenHash: hashSecret(accessToken) },
      include: { user: { select: { status: true } } },
    });
    const now = new Date();
    if (
      !grant ||
      grant.accessExpiresAt <= now ||
      grant.user.status !== UserStatus.active
    ) {
      return null;
    }
    if (
      !grant.lastUsedAt ||
      now.getTime() - grant.lastUsedAt.getTime() > OAUTH_LAST_USED_STEP_MS
    ) {
      await this.prisma.oAuthGrant.updateMany({
        where: { id: grant.id },
        data: { lastUsedAt: now },
      });
    }
    return { userId: grant.userId, access: grant.access };
  }

  /** Ends the grant either of its current tokens belongs to (RFC 7009). */
  async revokeByToken(clientId: string, token: string): Promise<void> {
    const hash = hashSecret(token);
    await this.prisma.oAuthGrant.deleteMany({
      where: {
        clientId,
        OR: [{ accessTokenHash: hash }, { refreshTokenHash: hash }],
      },
    });
  }

  async list(userId: string) {
    const grants = await this.prisma.oAuthGrant.findMany({
      where: { userId, refreshExpiresAt: { gt: new Date() } },
      orderBy: { createdAt: 'desc' },
      select: {
        id: true,
        access: true,
        createdAt: true,
        lastUsedAt: true,
        client: { select: { name: true } },
      },
    });
    return grants.map(({ client, ...grant }) => ({
      ...grant,
      appName: client.name,
    }));
  }

  /** True when the grant was this person's and is now gone. */
  async remove(userId: string, grantId: string): Promise<boolean> {
    const { count } = await this.prisma.oAuthGrant.deleteMany({
      where: { id: grantId, userId },
    });
    return count === 1;
  }

  async deleteExpired(): Promise<number> {
    const { count } = await this.prisma.oAuthGrant.deleteMany({
      where: { refreshExpiresAt: { lt: new Date() } },
    });
    return count;
  }
}
