import { Injectable } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { PrismaService } from '../prisma/prisma.service';
import { OAuthKeysService } from './oauth/oauth-keys.service';
import type { ApiTokenScope } from '../generated/prisma/enums';
import {
  hasSessionEnded,
  sessionCheckSelect,
  type SessionClaims,
} from './sessions/session-version';

const AUTH_USER_SELECT = {
  id: true,
  email: true,
  name: true,
  profileImage: true,
  isAdmin: true,
  status: true,
  apiTokenScope: true,
  createdAt: true,
  updatedAt: true,
} as const;

export type AuthMethod = 'jwt' | 'apiToken' | 'oauth';

export type AuthUser = {
  id: string;
  email: string;
  name: string;
  profileImage: string | null;
  isAdmin: boolean;
  status: string;
  apiTokenScope: ApiTokenScope;
  authMethod: AuthMethod;
  createdAt: Date;
  updatedAt: Date;
  /** The sign-in session, for a session token. */
  sessionId?: string;
};

/** How this request was authenticated. `authMethod` is set by TokenResolverService. */
export type ApiTokenAuthUser = AuthUser & { authMethod: 'apiToken' };

/** True when the request authenticated via a static API token (PAT). */
export const isApiTokenAuth = (user: AuthUser): user is ApiTokenAuthUser =>
  user.authMethod === 'apiToken';

/**
 * True when the request carries a scoped credential (a static API token or an
 * OAuth access token). Session JWTs are always full-access.
 */
export const isScopeBoundAuth = (user: AuthUser): boolean =>
  user.authMethod !== 'jwt';

@Injectable()
export class TokenResolverService {
  constructor(
    private readonly jwtService: JwtService,
    private readonly prisma: PrismaService,
    private readonly oauthKeys: OAuthKeysService,
  ) {}

  async resolveUser(token: string): Promise<AuthUser | null> {
    const user = await this.resolveUserFromJwt(token);
    if (user) return user;
    const apiToken = await this.resolveUserFromApiToken(token);
    if (apiToken) return apiToken;
    return this.resolveUserFromOAuthToken(token);
  }

  private async resolveUserFromJwt(token: string): Promise<AuthUser | null> {
    try {
      const payload = this.jwtService.verify<
        { sub?: string; kind?: string } & SessionClaims
      >(token);

      // Session cookies are browser credentials, not bearer access tokens.
      if (payload?.kind === 'session') return null;
      if (typeof payload?.sub !== 'string' || !payload.sub) {
        return null;
      }

      const row = await this.prisma.user.findUnique({
        where: { id: payload.sub },
        select: { ...AUTH_USER_SELECT, ...sessionCheckSelect(payload) },
      });
      if (!row) return null;
      const { sessionVersion, refreshTokens, ...user } = row;
      if (hasSessionEnded(payload, { sessionVersion, refreshTokens })) {
        return null;
      }
      return {
        ...user,
        authMethod: 'jwt' as const,
        sessionId: typeof payload.sid === 'string' ? payload.sid : undefined,
      };
    } catch {
      return null;
    }
  }

  private async resolveUserFromApiToken(
    token: string,
  ): Promise<AuthUser | null> {
    const user = await this.prisma.user.findUnique({
      where: { apiToken: token },
      select: AUTH_USER_SELECT,
    });
    return user ? { ...user, authMethod: 'apiToken' as const } : null;
  }

  /** OAuth 2.1 RS256 access tokens carry their scope in the token itself. */
  private async resolveUserFromOAuthToken(
    token: string,
  ): Promise<AuthUser | null> {
    const claims = await this.oauthKeys.verifyAccessToken(token);
    if (!claims) return null;
    const user = await this.prisma.user.findUnique({
      where: { id: claims.sub },
      select: AUTH_USER_SELECT,
    });
    if (!user) return null;
    return {
      ...user,
      authMethod: 'oauth' as const,
      apiTokenScope: claims.scope === 'read-write' ? 'readWrite' : 'readOnly',
    };
  }
}
