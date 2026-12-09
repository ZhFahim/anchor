import { describe, it, expect, vi, beforeEach } from 'vitest';
import { OAuthTokenService } from './oauth-token.service';
import { OAuthCodeStore, PKCE } from './oauth-code.store';

/**
 * The store's behaviour these tests rely on, without a database: a code is
 * handed back exactly once. The store's own rules are covered by its spec
 * and end to end against Postgres.
 */
const memoryCodes = (): OAuthCodeStore => {
  const codes = new Map<string, Record<string, unknown>>();
  return {
    issue: (input: Record<string, unknown>) => {
      const code = `code-${codes.size + 1}`;
      codes.set(code, input);
      return Promise.resolve({
        code,
        authorizationCode: { ...input, code, used: false },
      });
    },
    consume: (code: string) => {
      const rec = codes.get(code);
      if (!rec) return Promise.resolve(null);
      codes.delete(code);
      return Promise.resolve({ ...rec, code, used: true });
    },
  } as unknown as OAuthCodeStore;
};

describe('OAuthTokenService', () => {
  const challenge = PKCE.challenge('verifier');

  let codes: OAuthCodeStore;
  let clients: { validateCredentials: ReturnType<typeof vi.fn> };
  let keys: { signAccessToken: ReturnType<typeof vi.fn> };
  let prisma: { refreshToken: { create: ReturnType<typeof vi.fn> } };
  let service: OAuthTokenService;

  beforeEach(() => {
    codes = memoryCodes();
    clients = {
      validateCredentials: vi
        .fn()
        .mockResolvedValue({ clientId: 'c1', isConfidential: false }),
    };
    keys = {
      signAccessToken: vi.fn().mockResolvedValue('signed-at'),
    };
    prisma = { refreshToken: { create: vi.fn().mockResolvedValue({}) } };
    service = new OAuthTokenService(
      codes,
      clients as never,
      keys as never,
      prisma as never,
    );
  });

  const issueCode = async () =>
    (
      await codes.issue({
        userId: 'u1',
        clientId: 'c1',
        redirectUri: 'https://app/cb',
        codeChallenge: challenge,
        scope: 'read-only',
        expiresAt: Date.now() + 60_000,
      })
    ).code;

  const success = (out: unknown) =>
    out as { access_token?: string; scope?: string; error?: string };

  it('exchanges a valid PKCE code for a scoped token', async () => {
    const code = await issueCode();
    const out = await service.token({
      grantType: 'authorization_code',
      code,
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeVerifier: 'verifier',
    });
    expect(success(out).error).toBeUndefined();
    expect(success(out).access_token).toBe('signed-at');
    expect(success(out).scope).toBe('read-only');
    expect(keys.signAccessToken).toHaveBeenCalledWith({
      sub: 'u1',
      clientId: 'c1',
      scope: 'read-only',
    });
  });

  it('rejects when the PKCE verifier does not match', async () => {
    const code = await issueCode();
    const out = await service.token({
      grantType: 'authorization_code',
      code,
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeVerifier: 'wrong',
    });
    expect(success(out).error).toBe('invalid_grant');
  });

  it('rejects a confidential client with a bad secret', async () => {
    clients.validateCredentials.mockResolvedValue(null);
    const out = await service.token({
      grantType: 'authorization_code',
      code: await issueCode(),
      clientId: 'c1',
      clientSecret: 'wrong',
      redirectUri: 'https://app/cb',
      codeVerifier: 'verifier',
    });
    expect(success(out).error).toBe('invalid_client');
  });

  it('rejects an unknown grant type', async () => {
    const out = await service.token({
      grantType: 'refresh_token',
      clientId: 'c1',
    });
    expect(success(out).error).toBe('invalid_grant');
  });

  it('rejects a replay of a consumed code', async () => {
    const code = await issueCode();
    await service.token({
      grantType: 'authorization_code',
      code,
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeVerifier: 'verifier',
    });
    const replay = await service.token({
      grantType: 'authorization_code',
      code,
      clientId: 'c1',
      redirectUri: 'https://app/cb',
      codeVerifier: 'verifier',
    });
    expect(success(replay).error).toBe('invalid_grant');
  });
});
