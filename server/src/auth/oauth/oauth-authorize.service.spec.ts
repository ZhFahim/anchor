import { describe, it, expect, vi, beforeEach } from 'vitest';
import { OAuthAuthorizeService } from './oauth-authorize.service';
import { OAuthCodeStore, PKCE } from './oauth-code.store';

describe('OAuthAuthorizeService', () => {
  let codes: OAuthCodeStore;
  let clients: { findById: ReturnType<typeof vi.fn> };
  let service: OAuthAuthorizeService;

  beforeEach(() => {
    codes = new OAuthCodeStore();
    clients = {
      findById: vi.fn().mockResolvedValue({
        name: 'App',
        redirectUris: ['https://app/cb'],
        scopes: ['read-only', 'read-write'],
      }),
    };
    service = new OAuthAuthorizeService(clients as never, codes);
  });

  it('records a pending consent for a valid client', async () => {
    const result = await service.authorize(
      'u1',
      {
        clientId: 'c1',
        redirectUri: 'https://app/cb',
        codeChallenge: PKCE.challenge('v'),
        scope: 'read-write',
      },
      'state-1',
    );
    expect('consentId' in result).toBe(true);
    if ('consentId' in result) {
      expect(result.clientName).toBe('App');
      expect(result.scopes).toEqual(['read-write']);
    }
  });

  it('rejects an unknown client', async () => {
    clients.findById.mockResolvedValue(null);
    const result = await service.authorize('u1', {
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeChallenge: 'x',
    });
    expect('error' in result && result.error).toBe('invalid_client');
  });

  it('rejects an unregistered redirect_uri', async () => {
    const result = await service.authorize('u1', {
      clientId: 'c1',
      redirectUri: 'https://evil.example/cb',
      codeChallenge: 'x',
    });
    expect('error' in result && result.error).toBe('invalid_request');
  });

  it('requires PKCE (code_challenge)', async () => {
    const result = await service.authorize('u1', {
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeChallenge: '',
    });
    expect('error' in result && result.error).toBe('invalid_request');
  });

  it('approve issues a code; deny redirects with access_denied', async () => {
    const result = await service.authorize('u1', {
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeChallenge: PKCE.challenge('v'),
    });
    if (!('consentId' in result)) throw new Error('expected consentId');

    const approved = service.completeConsent(result.consentId, 'u1', true);
    expect('code' in approved).toBe(true);
    if ('code' in approved) {
      expect(approved.redirectUri).toContain('code=');
    }

    const fresh = await service.authorize('u1', {
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeChallenge: PKCE.challenge('v'),
    });
    if (!('consentId' in fresh)) throw new Error('expected consentId');
    const denied = service.completeConsent(fresh.consentId, 'u1', false);
    expect('denied' in denied && denied.denied).toBe(true);
    if ('denied' in denied) {
      expect(denied.redirectUri).toContain('error=access_denied');
    }
  });

  it('rejects a consent decision from a different user', async () => {
    const result = await service.authorize('u1', {
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeChallenge: PKCE.challenge('v'),
    });
    if (!('consentId' in result)) throw new Error('expected consentId');

    const wrong = service.completeConsent(result.consentId, 'u2', true);
    expect('error' in wrong && wrong.error).toBe('invalid_request');
  });
});
