import { describe, it, expect, vi, beforeEach } from 'vitest';
import { OAuthAuthorizeService } from './oauth-authorize.service';
import { OAuthCodeStore, PKCE } from './oauth-code.store';

/**
 * The store's behaviour these tests rely on, without a database: ids are
 * handed out and each is handed back exactly once. The store's own rules
 * are covered by its spec and end to end against Postgres.
 */
const memoryCodes = (): OAuthCodeStore => {
  const consents = new Map<string, Record<string, unknown>>();
  let n = 0;
  return {
    storeConsent: (input: Record<string, unknown>) => {
      const id = `consent-${++n}`;
      consents.set(id, input);
      return Promise.resolve(id);
    },
    takeConsent: (id: string) => {
      const rec = consents.get(id);
      if (!rec) return Promise.resolve(null);
      consents.delete(id);
      return Promise.resolve({
        ...rec,
        consentId: id,
        expiresAt: Date.now() + 60_000,
      });
    },
    issue: (input: Record<string, unknown>) => {
      const code = `code-${++n}`;
      return Promise.resolve({
        code,
        authorizationCode: { ...input, code, used: false },
      });
    },
    consume: () => Promise.resolve(null),
  } as unknown as OAuthCodeStore;
};

describe('OAuthAuthorizeService', () => {
  let codes: OAuthCodeStore;
  let clients: { findById: ReturnType<typeof vi.fn> };
  let service: OAuthAuthorizeService;

  beforeEach(() => {
    codes = memoryCodes();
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

    const approved = await service.completeConsent(
      result.consentId,
      'u1',
      true,
    );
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
    const denied = await service.completeConsent(fresh.consentId, 'u1', false);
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

    const wrong = await service.completeConsent(result.consentId, 'u2', true);
    expect('error' in wrong && wrong.error).toBe('invalid_request');
  });
});
