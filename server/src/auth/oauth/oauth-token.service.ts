import { Injectable } from '@nestjs/common';
import { UserStatus } from '../../generated/prisma/enums';
import { PrismaService } from '../../prisma/prisma.service';
import { OAuthClientService } from './oauth-client.service';
import { OAuthError } from './oauth.error';
import { OAuthGrantService, type OAuthTokens } from './oauth-grant.service';
import { hashSecret, pkceMatches } from './oauth-secrets.util';

export interface TokenRequest {
  grantType?: string;
  clientId?: string;
  clientSecret?: string;
  code?: string;
  redirectUri?: string;
  codeVerifier?: string;
  refreshToken?: string;
}

/** The token endpoint: a one-time code or a refresh token in, tokens out. */
@Injectable()
export class OAuthTokenService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clients: OAuthClientService,
    private readonly grants: OAuthGrantService,
  ) {}

  async token(request: TokenRequest): Promise<OAuthTokens> {
    if (
      request.grantType !== 'authorization_code' &&
      request.grantType !== 'refresh_token'
    ) {
      throw new OAuthError(
        'unsupported_grant_type',
        'grant_type must be authorization_code or refresh_token',
      );
    }
    const client = await this.clients.authenticate(
      request.clientId,
      request.clientSecret,
    );
    return request.grantType === 'authorization_code'
      ? this.redeemCode(client.id, request)
      : this.refresh(client.id, request);
  }

  async revoke(request: {
    clientId?: string;
    clientSecret?: string;
    token?: string;
  }): Promise<void> {
    const client = await this.clients.authenticate(
      request.clientId,
      request.clientSecret,
    );
    if (request.token) {
      await this.grants.revokeByToken(client.id, request.token);
    }
  }

  private async redeemCode(
    clientId: string,
    request: TokenRequest,
  ): Promise<OAuthTokens> {
    const invalid = () =>
      new OAuthError(
        'invalid_grant',
        'The code is wrong, expired or already used',
      );
    if (!request.code || !request.redirectUri || !request.codeVerifier) {
      throw new OAuthError(
        'invalid_request',
        'code, redirect_uri and code_verifier are required',
      );
    }

    const code = await this.prisma.oAuthCode.findUnique({
      where: { codeHash: hashSecret(request.code) },
      include: { user: { select: { status: true } } },
    });
    if (!code) throw invalid();
    // The delete is what spends the code: only one of two racing requests
    // gets a count of 1, and a failed try spends it too.
    const { count } = await this.prisma.oAuthCode.deleteMany({
      where: { id: code.id },
    });
    if (
      count !== 1 ||
      code.expiresAt <= new Date() ||
      code.clientId !== clientId ||
      code.redirectUri !== request.redirectUri ||
      code.user.status !== UserStatus.active ||
      !pkceMatches(code.codeChallenge, request.codeVerifier)
    ) {
      throw invalid();
    }

    return this.prisma.$transaction(async (tx) => {
      await tx.oAuthClient.updateMany({
        where: { id: clientId, authorizedAt: null },
        data: { authorizedAt: new Date() },
      });
      return this.grants.create(tx, {
        userId: code.userId,
        clientId,
        access: code.access,
      });
    });
  }

  private async refresh(
    clientId: string,
    request: TokenRequest,
  ): Promise<OAuthTokens> {
    if (!request.refreshToken) {
      throw new OAuthError('invalid_request', 'refresh_token is required');
    }
    const tokens = await this.grants.refresh(clientId, request.refreshToken);
    if (!tokens) {
      throw new OAuthError(
        'invalid_grant',
        'The refresh token is wrong or expired',
      );
    }
    return tokens;
  }
}
