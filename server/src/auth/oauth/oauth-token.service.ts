import { Injectable } from '@nestjs/common';
import { randomBytes, randomUUID } from 'crypto';
import { PrismaService } from '../../prisma/prisma.service';
import { UserStatus } from '../../generated/prisma/enums';
import { REFRESH_TOKEN_VALIDITY_DAYS } from '../constants/auth.constants';
import { OAuthCodeStore, PKCE } from './oauth-code.store';
import { OAuthClientService } from './oauth-client.service';
import { OAuthKeysService } from './oauth-keys.service';

export interface OAuthTokenRequest {
  grantType: 'authorization_code' | 'refresh_token';
  code?: string;
  redirectUri?: string;
  refreshToken?: string;
  clientId: string;
  /** Confidential clients must present their secret (client_secret_post). */
  clientSecret?: string;
  /** PKCE code_verifier (RFC 7636) — required per OAuth 2.1 (require_pkce). */
  codeVerifier?: string;
  scope?: string;
}

export type OAuthTokenError =
  'invalid_grant' | 'invalid_client' | 'unsupported_grant_type';

export type OAuthTokenResult =
  | {
      error: OAuthTokenError;
      error_description: string;
    }
  | {
      access_token: string;
      token_type: 'Bearer';
      expires_in: number;
      refresh_token: string;
      scope: string;
    };

const ACCESS_TOKEN_EXPIRES_IN = 900; // 15 minutes

/**
 * The OAuth token endpoint: exchanges a single-use, PKCE-verified authorization
 * code (or a rotated refresh token) for an RS256 access token + refresh token.
 * Access tokens are issued by `OAuthKeysService` (standard `jose`); refresh
 * tokens are opaque, stored with their scope/client so refresh re-issues a
 * scope-bound token. Confidential clients authenticate with their secret.
 */
@Injectable()
export class OAuthTokenService {
  constructor(
    private readonly codes: OAuthCodeStore,
    private readonly clients: OAuthClientService,
    private readonly keys: OAuthKeysService,
    private readonly prisma: PrismaService,
  ) {}

  async token(req: OAuthTokenRequest): Promise<OAuthTokenResult> {
    if (!req.clientId) {
      return this.error('invalid_client', 'client_id is required');
    }
    const client = await this.clients.validateCredentials(
      req.clientId,
      req.clientSecret,
    );
    if (!client) {
      return this.error('invalid_client', 'Client authentication failed');
    }

    if (req.grantType === 'authorization_code') {
      return this.codeGrant(req);
    }
    if (req.grantType === 'refresh_token') {
      return this.refreshGrant(req);
    }
    return this.error(
      'unsupported_grant_type',
      'grant_type must be authorization_code or refresh_token',
    );
  }

  private async codeGrant(req: OAuthTokenRequest): Promise<OAuthTokenResult> {
    if (!req.code || !req.redirectUri) {
      return this.error('invalid_grant', 'Missing required parameters');
    }

    const code = await this.codes.consume(req.code);
    if (!code) {
      return this.error(
        'invalid_grant',
        'Authorization code is invalid, expired, or already used',
      );
    }
    if (
      code.clientId !== req.clientId ||
      code.redirectUri !== req.redirectUri
    ) {
      return this.error(
        'invalid_grant',
        'client_id or redirect_uri does not match the code',
      );
    }

    // OAuth 2.1 mandates PKCE. If the code was issued with a challenge, the
    // verifier must match; refuse otherwise.
    if (code.codeChallenge) {
      if (!req.codeVerifier) {
        return this.error('invalid_grant', 'PKCE code_verifier required');
      }
      if (PKCE.challenge(req.codeVerifier) !== code.codeChallenge) {
        return this.error('invalid_grant', 'PKCE verification failed');
      }
    }

    return this.issueTokens(code.userId, req.clientId, code.scope);
  }

  private async refreshGrant(
    req: OAuthTokenRequest,
  ): Promise<OAuthTokenResult> {
    if (!req.refreshToken) {
      return this.error('invalid_grant', 'refresh_token is required');
    }

    const stored = await this.prisma.refreshToken.findUnique({
      where: { token: req.refreshToken },
      include: { user: true },
    });
    if (!stored || stored.clientId !== req.clientId) {
      return this.error('invalid_grant', 'Invalid refresh token');
    }
    if (stored.expiresAt < new Date()) {
      await this.prisma.refreshToken.deleteMany({ where: { id: stored.id } });
      return this.error('invalid_grant', 'Refresh token has expired');
    }
    if (stored.user.status !== UserStatus.active) {
      return this.error('invalid_grant', 'Account pending approval');
    }

    // Rotate: revoke the old refresh token, issue a fresh pair.
    await this.prisma.refreshToken.deleteMany({ where: { id: stored.id } });
    return this.issueTokens(
      stored.userId,
      req.clientId,
      stored.scope ?? 'read-only',
      stored.sessionId,
    );
  }

  private async issueTokens(
    userId: string,
    clientId: string,
    scope: string,
    // A refresh keeps the session its first token started.
    sessionId: string = randomUUID(),
  ): Promise<Extract<OAuthTokenResult, { access_token: string }>> {
    const access_token = await this.keys.signAccessToken({
      sub: userId,
      clientId,
      scope: scope.includes('read-write') ? 'read-write' : 'read-only',
    });

    const refresh_token = randomBytes(32).toString('hex');
    const expiresAt = new Date();
    expiresAt.setDate(expiresAt.getDate() + REFRESH_TOKEN_VALIDITY_DAYS);
    await this.prisma.refreshToken.create({
      data: {
        token: refresh_token,
        userId,
        expiresAt,
        sessionId,
        scope,
        clientId,
      },
    });

    return {
      access_token,
      token_type: 'Bearer',
      expires_in: ACCESS_TOKEN_EXPIRES_IN,
      refresh_token,
      scope: scope.includes('read-write') ? 'read-write' : 'read-only',
    };
  }

  /**
   * RFC 7009: revoke a refresh token (access tokens are short-lived JWTs).
   * Only OAuth-issued refresh tokens (which carry a clientId) are revocable;
   * app-session refresh tokens are left untouched.
   */
  async revoke(token: string, clientId?: string): Promise<void> {
    if (!token) return;
    try {
      await this.prisma.refreshToken.deleteMany({
        where: {
          token,
          clientId: { not: null },
          ...(clientId ? { clientId } : {}),
        },
      });
    } catch {
      // Silently ignore — don't leak whether a token existed.
    }
  }

  private error(
    error: OAuthTokenError,
    error_description: string,
  ): OAuthTokenResult {
    return { error, error_description };
  }
}
