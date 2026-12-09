import { Injectable } from '@nestjs/common';
import { OAuthCodeStore } from './oauth-code.store';
import { OAuthClientService } from './oauth-client.service';

export interface OAuthAuthorizeRequest {
  clientId: string;
  redirectUri: string;
  /** Base64url SHA-256 code_challenge (RFC 7636 S256). */
  codeChallenge: string;
  /** OAuth 2.1 only supports the `code` response type. */
  responseType?: string;
  /** OAuth 2.1 only supports the `S256` code_challenge_method. */
  codeChallengeMethod?: string;
  scope?: string;
}

export type OAuthAuthorizeResult =
  | {
      error: 'invalid_client' | 'invalid_request';
      error_description: string;
    }
  | {
      consentId: string;
      clientName: string;
      scopes: string[];
      redirectUri: string;
      state?: string;
    };

export type OAuthConsentResult =
  | { error: 'invalid_request'; error_description: string }
  | { denied: true; redirectUri: string; state?: string }
  | { code: string; redirectUri: string; state?: string };

/**
 * The OAuth authorization endpoint: verifies the client + redirect, response
 * type and PKCE, then records a pending consent request (rendered to the
 * resource owner as a consent screen). Approving the consent issues a
 * short-lived single-use authorization code bound to the client/redirect,
 * the PKCE challenge, and the requesting user.
 */
@Injectable()
export class OAuthAuthorizeService {
  constructor(
    private readonly clients: OAuthClientService,
    private readonly codes: OAuthCodeStore,
  ) {}

  async authorize(
    userId: string,
    req: OAuthAuthorizeRequest,
    state?: string,
  ): Promise<OAuthAuthorizeResult> {
    const client = await this.clients.findById(req.clientId);
    if (!client) {
      return {
        error: 'invalid_client',
        error_description: 'Unknown client_id',
      };
    }
    if (!client.redirectUris.includes(req.redirectUri)) {
      return {
        error: 'invalid_request',
        error_description: 'redirect_uri is not registered',
      };
    }
    if (req.responseType !== undefined && req.responseType !== 'code') {
      return {
        error: 'invalid_request',
        error_description: 'response_type must be "code"',
      };
    }
    if (!req.codeChallenge) {
      return {
        error: 'invalid_request',
        error_description: 'OAuth 2.1 requires PKCE (code_challenge)',
      };
    }
    if (req.codeChallengeMethod && req.codeChallengeMethod !== 'S256') {
      return {
        error: 'invalid_request',
        error_description: 'code_challenge_method must be "S256"',
      };
    }

    const scope = this.normalizeScope(req.scope, client.scopes);
    const consentId = await this.codes.storeConsent({
      userId,
      clientId: req.clientId,
      clientName: client.name,
      redirectUri: req.redirectUri,
      codeChallenge: req.codeChallenge,
      scope,
      state,
    });

    return {
      consentId,
      clientName: client.name,
      scopes: scope.split(' '),
      redirectUri: req.redirectUri,
      state,
    };
  }

  /**
   * Approve/deny a pending consent; on approve, issue the authorization code.
   * The deciding user must be the user the consent was recorded for, so one
   * user cannot approve another's consent.
   */
  async completeConsent(
    consentId: string,
    userId: string,
    approved: boolean,
  ): Promise<OAuthConsentResult> {
    const consent = await this.codes.takeConsent(consentId);
    if (!consent) {
      return {
        error: 'invalid_request',
        error_description:
          'Consent expired or already used. Please start the flow again.',
      };
    }
    if (consent.userId !== userId) {
      return {
        error: 'invalid_request',
        error_description: 'This consent does not belong to the current user.',
      };
    }

    const redirect = (extra: string) => {
      const sep = consent.redirectUri.includes('?') ? '&' : '?';
      return {
        redirectUri: `${consent.redirectUri}${sep}${extra}`,
      };
    };

    if (!approved) {
      const state = consent.state
        ? `&state=${encodeURIComponent(consent.state)}`
        : '';
      return {
        denied: true,
        ...redirect(`error=access_denied${state}`),
      };
    }

    const { code } = await this.codes.issue({
      userId: consent.userId,
      clientId: consent.clientId,
      redirectUri: consent.redirectUri,
      codeChallenge: consent.codeChallenge,
      scope: consent.scope,
      expiresAt: Date.now() + 10 * 60 * 1000,
    });
    const state = consent.state
      ? `&state=${encodeURIComponent(consent.state)}`
      : '';
    return {
      code,
      ...redirect(`code=${encodeURIComponent(code)}${state}`),
    };
  }

  /**
   * The granted scope is the intersection of what the client requested and what
   * the client was registered with, so a client registered read-only can never
   * obtain read-write.
   */
  private normalizeScope(
    requestedScope?: string,
    registered: string[] = [],
  ): string {
    const allowed = registered.length > 0 ? registered : ['read-only'];
    const requested = (requestedScope ?? 'read-only')
      .split(/\s+/)
      .filter((s) => s === 'read-only' || s === 'read-write');
    const granted = requested.filter((s) => allowed.includes(s));
    if (granted.length > 0) return granted.join(' ');
    return allowed.includes('read-only')
      ? 'read-only'
      : (allowed[0] ?? 'read-only');
  }
}
