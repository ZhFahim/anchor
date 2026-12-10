import { beforeAll, beforeEach, describe, expect, it, vi } from 'vitest';
import { HttpException } from '@nestjs/common';
import {
  allowInsecureRequests,
  authorizationCodeGrant,
  buildEndSessionUrl,
  discovery,
  skipStateCheck,
  type Configuration,
} from 'openid-client';
import { SignJWT, generateKeyPair, type JWTPayload } from 'jose';
import { OidcClientService } from './oidc-client.service';
import { OidcConfigService } from './oidc-config.service';

const keys = vi.hoisted(() => ({
  publicKey: undefined as CryptoKey | undefined,
}));

// The provider's key set, served from memory instead of its jwks_uri.
vi.mock('jose', async (importOriginal) => ({
  ...(await importOriginal<typeof import('jose')>()),
  createRemoteJWKSet: vi.fn(() => () => Promise.resolve(keys.publicKey)),
}));

vi.mock('openid-client', () => ({
  discovery: vi.fn(() => Promise.resolve({ server: 'configuration' })),
  buildAuthorizationUrl: vi.fn(() => new URL('https://idp.example.com/auth')),
  authorizationCodeGrant: vi.fn(() =>
    Promise.resolve({ access_token: 'idp-token' }),
  ),
  fetchUserInfo: vi.fn(() => Promise.resolve({ sub: 'sub-1' })),
  randomState: vi.fn(() => 'state-1'),
  randomPKCECodeVerifier: vi.fn(() => 'verifier'),
  calculatePKCECodeChallenge: vi.fn(() => 'challenge'),
  skipSubjectCheck: Symbol('skipSubjectCheck'),
  skipStateCheck: Symbol('skipStateCheck'),
  ClientSecretPost: vi.fn(() => ({ auth: 'client-secret' })),
  allowInsecureRequests: vi.fn(),
  buildEndSessionUrl: vi.fn(() => new URL('https://idp.example.com/logout')),
}));

const configService = {
  getConfig: vi.fn(),
  getAppUrl: vi.fn(() => 'https://notes.example.com'),
  getOidcCallbackUrl: vi.fn(
    () => 'https://notes.example.com/api/auth/oidc/callback',
  ),
};

describe('OidcClientService', () => {
  let service: OidcClientService;

  beforeEach(() => {
    vi.clearAllMocks();
    service = new OidcClientService(
      configService as unknown as OidcConfigService,
    );
  });

  const configure = (issuerUrl: string) =>
    configService.getConfig.mockResolvedValue({
      enabled: true,
      issuerUrl,
      clientId: 'anchor-client',
      clientSecret: 'secret-1',
    });

  describe('getConfiguration', () => {
    it('allows plain http issuers (self-hosted LAN setups, #250)', async () => {
      configure('http://192.168.1.10:9000');

      await service.getConfiguration();

      expect(discovery).toHaveBeenCalledWith(
        new URL('http://192.168.1.10:9000'),
        'anchor-client',
        {
          redirect_uris: ['https://notes.example.com/api/auth/oidc/callback'],
          response_types: ['code'],
        },
        expect.anything(),
        { execute: [allowInsecureRequests] },
      );
    });

    it('keeps TLS-only enforcement for https issuers', async () => {
      configure('https://auth.example.com');

      await service.getConfiguration();

      const options = vi.mocked(discovery).mock.calls[0][4];
      expect(options).toBeUndefined();
    });

    it('uses the configured client secret for confidential clients', async () => {
      configure('https://auth.example.com');

      await service.getConfiguration();

      expect(vi.mocked(discovery).mock.calls[0][3]).toEqual({
        auth: 'client-secret',
      });
    });

    it('uses the public (no-secret) client auth without a secret', async () => {
      configure('https://auth.example.com');
      configService.getConfig.mockResolvedValue({
        enabled: true,
        issuerUrl: 'https://auth.example.com',
        clientId: 'anchor-client',
      });

      await service.getConfiguration();

      expect(typeof vi.mocked(discovery).mock.calls[0][3]).toBe('function');
    });
  });

  describe('exchangeMobileCode (#118)', () => {
    it('redeems the app code with the PKCE verifier and the expected nonce', async () => {
      configure('https://auth.example.com');

      await service.exchangeMobileCode('app-code', 'verifier-1', 'n-1');

      expect(authorizationCodeGrant).toHaveBeenCalledWith(
        expect.anything(),
        new URL('anchor://oidc/callback?code=app-code'),
        {
          expectedState: skipStateCheck,
          pkceCodeVerifier: 'verifier-1',
          expectedNonce: 'n-1',
        },
      );
    });

    it('carries the RFC 9207 iss parameter when the provider sent one', async () => {
      configure('https://auth.example.com');

      await service.exchangeMobileCode(
        'app-code',
        'verifier-1',
        'n-1',
        'https://auth.example.com',
      );

      const callbackUrl = vi.mocked(authorizationCodeGrant).mock.calls[0][1];
      expect((callbackUrl as URL).href).toBe(
        'anchor://oidc/callback?code=app-code&iss=' +
          encodeURIComponent('https://auth.example.com'),
      );
    });

    it('omits the nonce check when the app saw no nonce (fail closed)', async () => {
      configure('https://auth.example.com');

      await service.exchangeMobileCode('app-code', 'verifier-1');

      const checks = vi.mocked(authorizationCodeGrant).mock.calls[0][2];
      expect(checks).toEqual({
        expectedState: skipStateCheck,
        pkceCodeVerifier: 'verifier-1',
        // No expectedNonce key: openid-client then expects the id token to
        // carry no nonce claim and rejects one that does.
      });
    });
  });

  describe('provider metadata', () => {
    const ISSUER = 'https://auth.example.com';

    const serving = (metadata: Record<string, string>) =>
      vi.mocked(discovery).mockResolvedValue({
        serverMetadata: () => ({ issuer: ISSUER, ...metadata }),
      } as unknown as Configuration);

    beforeEach(() => configure(ISSUER));

    it('lists the endpoints the phone needs', async () => {
      serving({
        authorization_endpoint: `${ISSUER}/authorize`,
        token_endpoint: `${ISSUER}/token`,
        end_session_endpoint: `${ISSUER}/logout`,
      });

      await expect(service.endpoints()).resolves.toEqual({
        authorizationEndpoint: `${ISSUER}/authorize`,
        tokenEndpoint: `${ISSUER}/token`,
        endSessionEndpoint: `${ISSUER}/logout`,
      });
    });

    it('turns down a provider without a token endpoint', async () => {
      serving({ authorization_endpoint: `${ISSUER}/authorize` });

      await expect(service.endpoints()).rejects.toSatisfy(
        (error: unknown) =>
          (
            (error as HttpException).getResponse() as {
              code?: string;
            }
          ).code === 'OIDC_MISCONFIGURED',
      );
    });

    it('sends the browser back to the callback after the provider sign-out', async () => {
      serving({ end_session_endpoint: `${ISSUER}/logout` });

      await service.signOutUrl('id-token');

      expect(buildEndSessionUrl).toHaveBeenCalledWith(expect.anything(), {
        id_token_hint: 'id-token',
        post_logout_redirect_uri:
          'https://notes.example.com/api/auth/oidc/callback',
        state: 'signed-out',
      });
    });

    it('gives no sign-out URL when the provider has no sign-out page', async () => {
      serving({});

      await expect(service.signOutUrl('id-token')).resolves.toBeUndefined();
      expect(buildEndSessionUrl).not.toHaveBeenCalled();
    });
  });

  describe('verifyLogoutToken', () => {
    const ISSUER = 'https://auth.example.com';
    const EVENT = 'http://schemas.openid.net/event/backchannel-logout';
    let privateKey: CryptoKey;

    beforeAll(async () => {
      const pair = await generateKeyPair('RS256');
      privateKey = pair.privateKey;
      keys.publicKey = pair.publicKey;
    });

    beforeEach(() => {
      configure(ISSUER);
      vi.mocked(discovery).mockResolvedValue({
        serverMetadata: () => ({
          issuer: ISSUER,
          jwks_uri: `${ISSUER}/jwks`,
        }),
      } as unknown as Configuration);
    });

    const claims = (extra: JWTPayload = {}): JWTPayload => ({
      sub: 'sub-1',
      sid: 'idp-session',
      events: { [EVENT]: {} },
      jti: 'jti-1',
      ...extra,
    });

    const signed = (
      payload: JWTPayload,
      {
        audience = 'anchor-client',
        issuer = ISSUER,
        issuedAt = Math.floor(Date.now() / 1000),
      } = {},
    ) =>
      new SignJWT(payload)
        .setProtectedHeader({ alg: 'RS256', typ: 'logout+jwt' })
        .setIssuer(issuer)
        .setAudience(audience)
        .setIssuedAt(issuedAt)
        .sign(privateKey);

    const refusal = (token: Promise<string> | string) =>
      Promise.resolve(token)
        .then((t) => service.verifyLogoutToken(t))
        .then(
          () => undefined,
          (error: unknown) =>
            ((error as HttpException).getResponse() as { code?: string }).code,
        );

    it('returns who a valid token signs out', async () => {
      await expect(
        service.verifyLogoutToken(await signed(claims())),
      ).resolves.toEqual({ sub: 'sub-1', sid: 'idp-session' });
    });

    it('accepts a token signed with the client secret', async () => {
      const token = await new SignJWT(claims())
        .setProtectedHeader({ alg: 'HS256' })
        .setIssuer(ISSUER)
        .setAudience('anchor-client')
        .setIssuedAt()
        .sign(new TextEncoder().encode('secret-1'));

      await expect(service.verifyLogoutToken(token)).resolves.toEqual({
        sub: 'sub-1',
        sid: 'idp-session',
      });
    });

    it('turns down a token signed with another secret', async () => {
      const token = await new SignJWT(claims())
        .setProtectedHeader({ alg: 'HS256' })
        .setIssuer(ISSUER)
        .setAudience('anchor-client')
        .setIssuedAt()
        .sign(new TextEncoder().encode('guessed'));

      expect(await refusal(token)).toBe('OIDC_LOGOUT_TOKEN_INVALID');
    });

    it.each([
      ['for another client', () => signed(claims(), { audience: 'other' })],
      [
        'from another issuer',
        () => signed(claims(), { issuer: 'https://evil.example.com' }),
      ],
      [
        'issued long ago',
        () =>
          signed(claims(), {
            issuedAt: Math.floor(Date.now() / 1000) - 60 * 60,
          }),
      ],
      ['without the logout event', () => signed(claims({ events: {} }))],
      ['with a nonce', () => signed(claims({ nonce: 'n-1' }))],
      ['without a jti', () => signed(claims({ jti: undefined }))],
      [
        'naming neither a person nor a session',
        () => signed(claims({ sub: undefined, sid: undefined })),
      ],
      ['that is not a JWT', () => Promise.resolve('not-a-token')],
      [
        'that is unsigned',
        () =>
          Promise.resolve(
            `${Buffer.from('{"alg":"none"}').toString('base64url')}.${Buffer.from(
              JSON.stringify({
                ...claims(),
                iss: ISSUER,
                aud: 'anchor-client',
                iat: Math.floor(Date.now() / 1000),
              }),
            ).toString('base64url')}.`,
          ),
      ],
    ])('turns down a token %s', async (_, token) => {
      expect(await refusal(token())).toBe('OIDC_LOGOUT_TOKEN_INVALID');
    });

    it('accepts a token that names only the session', async () => {
      await expect(
        service.verifyLogoutToken(await signed(claims({ sub: undefined }))),
      ).resolves.toEqual({ sid: 'idp-session' });
    });
  });
});
