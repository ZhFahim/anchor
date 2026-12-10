import { BadRequestException, Inject, Injectable } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import { AppConfig } from '../../config/configuration';
import type { OAuthClient } from '../../generated/prisma/client';
import { TokenAccess } from '../../generated/prisma/enums';
import { PrismaService } from '../../prisma/prisma.service';
import { OAuthClientService } from './oauth-client.service';
import { OAUTH_CODE_TTL_MS, requestedAccess } from './oauth.constants';
import {
  hashSecret,
  isPkceChallenge,
  randomSecret,
} from './oauth-secrets.util';
import {
  redirectDestination,
  redirectUriMatches,
  redirectWith,
} from './redirect-uri.util';

/** What an app sent the person's browser to the approval page with. */
export interface AuthorizationRequest {
  clientId: string;
  redirectUri: string;
  responseType?: string;
  codeChallenge?: string;
  codeChallengeMethod?: string;
  scope?: string;
  state?: string;
}

export interface AuthorizationDecision extends AuthorizationRequest {
  isAllowed: boolean;
  /** The access the person chose; never more than the app asked for. */
  access?: TokenAccess;
}

const refused = (message: string) =>
  coded(new BadRequestException(message), ErrorCode.OAUTH_REQUEST_INVALID);

/**
 * The approval step. Nothing is kept between showing the request and the
 * answer: the page sends the request again with the answer and it is checked
 * again, so there is no pending record to steal or replay.
 */
@Injectable()
export class OAuthAuthorizationService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clients: OAuthClientService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  /** What the approval page shows. Throws when the request must not go on. */
  async describe(request: AuthorizationRequest) {
    const client = await this.check(request);
    return {
      appName: client.name,
      returnsTo: redirectDestination(request.redirectUri),
      canEdit: requestedAccess(request.scope) === TokenAccess.readWrite,
    };
  }

  /** The address to send the browser back to the app with. */
  async decide(
    userId: string,
    decision: AuthorizationDecision,
  ): Promise<{ redirectTo: string }> {
    const client = await this.check(decision);
    const answer = { state: decision.state, iss: this.appConfig.appUrl };

    if (!decision.isAllowed) {
      return {
        redirectTo: redirectWith(decision.redirectUri, {
          error: 'access_denied',
          ...answer,
        }),
      };
    }

    const access =
      decision.access === TokenAccess.readOnly
        ? TokenAccess.readOnly
        : requestedAccess(decision.scope);
    const code = randomSecret();
    await this.prisma.oAuthCode.create({
      data: {
        codeHash: hashSecret(code),
        userId,
        clientId: client.id,
        redirectUri: decision.redirectUri,
        codeChallenge: decision.codeChallenge as string,
        access,
        expiresAt: new Date(Date.now() + OAUTH_CODE_TTL_MS),
      },
    });
    return {
      redirectTo: redirectWith(decision.redirectUri, { code, ...answer }),
    };
  }

  // The browser is never sent to an address that fails these checks, so every
  // failure is shown on the approval page instead (RFC 6749, section 4.1.2.1).
  private async check(request: AuthorizationRequest): Promise<OAuthClient> {
    const client = await this.clients.find(request.clientId);
    if (!client) throw refused('Unknown app');
    if (!redirectUriMatches(client.redirectUris, request.redirectUri)) {
      throw refused('The return address is not one the app registered');
    }
    if (request.responseType !== 'code') {
      throw refused('response_type must be "code"');
    }
    if (
      !request.codeChallenge ||
      !isPkceChallenge(request.codeChallenge) ||
      request.codeChallengeMethod !== 'S256'
    ) {
      throw refused('A PKCE code_challenge with the S256 method is required');
    }
    return client;
  }
}
