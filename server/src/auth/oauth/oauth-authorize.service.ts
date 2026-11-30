import { Injectable } from '@nestjs/common';
import { OAuthCodeStore } from './oauth-code.store';
import { OAuthClientService } from './oauth-client.service';

export interface OAuthAuthorizeRequest {
  clientId: string;
  redirectUri: string;
  /** Base64url SHA-256 code_challenge (RFC 7636 S256). */
  codeChallenge: string;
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
 * The OAuth authorization endpoint: verifies the client + redirect and PKCE,
 * then records a pending consent request (rendered to the resource owner as a
 * consent screen). Approving the consent issues a short-lived single-use
 * authorization code bound to the client/redirect and the PKCE challenge.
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
    const client = await this.clients.validateCredentials(req.clientId);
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
    if (!req.codeChallenge) {
      return {
        error: 'invalid_request',
        error_description: 'OAuth 2.1 requires PKCE (code_challenge)',
      };
    }

    const scope = this.normalizeScope(req.scope);
    const consentId = this.codes.storeConsent({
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

  /** Approve/deny a pending consent; on approve, issue the authorization code. */
  completeConsent(consentId: string, approved: boolean): OAuthConsentResult {
    const consent = this.codes.takeConsent(consentId);
    if (!consent) {
      return {
        error: 'invalid_request',
        error_description:
          'Consent expired or already used. Please start the flow again.',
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

    const { code } = this.codes.issue({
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

  private normalizeScope(scope?: string): string {
    const requested = (scope ?? 'read-only')
      .split(/\s+/)
      .filter((s) => s === 'read-only' || s === 'read-write');
    return requested.length ? requested.join(' ') : 'read-only';
  }
}
