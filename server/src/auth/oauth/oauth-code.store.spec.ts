import { describe, it, expect } from 'vitest';
import { OAuthCodeStore, PKCE } from './oauth-code.store';

describe('OAuthCodeStore', () => {
  const issue = (store: OAuthCodeStore) =>
    store.issue({
      userId: 'u1',
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeChallenge: PKCE.challenge('verifier'),
      scope: 'read-only',
      expiresAt: Date.now() + 60_000,
    });

  it('issues a code that can be consumed exactly once', () => {
    const store = new OAuthCodeStore();
    const { code } = issue(store);
    expect(store.consume(code)).toMatchObject({ userId: 'u1' });
    expect(store.consume(code)).toBeNull();
  });

  it('rejects expired codes', () => {
    const store = new OAuthCodeStore();
    const { code } = store.issue({
      userId: 'u1',
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeChallenge: null,
      scope: 'read-only',
      expiresAt: Date.now() - 1,
    });
    expect(store.consume(code)).toBeNull();
  });

  it('stores and consumes pending consent exactly once', () => {
    const store = new OAuthCodeStore();
    const id = store.storeConsent({
      userId: 'u1',
      clientId: 'c1',
      clientName: 'App',
      redirectUri: 'https://app/cb',
      codeChallenge: PKCE.challenge('v'),
      scope: 'read-only',
    });
    const rec = store.takeConsent(id);
    expect(rec).toMatchObject({ clientName: 'App', scope: 'read-only' });
    expect(store.takeConsent(id)).toBeNull();
  });
});

describe('PKCE', () => {
  it('computes a deterministic base64url SHA-256 challenge', () => {
    const challenge = PKCE.challenge('verifier');
    expect(challenge).toBe(PKCE.challenge('verifier'));
    expect(challenge).not.toBe(PKCE.challenge('other'));
    // base64url of a 32-byte digest is 43 characters with no padding.
    expect(challenge).toMatch(/^[A-Za-z0-9_-]{43}$/);
  });
});
