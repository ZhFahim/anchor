import { beforeEach, describe, expect, it, vi } from 'vitest';
import { HttpException } from '@nestjs/common';
import {
  allowInsecureRequests,
  authorizationCodeGrant,
  discovery,
  skipStateCheck,
  type Configuration,
} from 'openid-client';
import { OidcClientService } from './oidc-client.service';
import { OidcConfigService } from './oidc-config.service';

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

  describe('endpoints', () => {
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
      });

      await expect(service.endpoints()).resolves.toEqual({
        authorizationEndpoint: `${ISSUER}/authorize`,
        tokenEndpoint: `${ISSUER}/token`,
      });
    });

    it('turns down a provider without a token endpoint', async () => {
      serving({ authorization_endpoint: `${ISSUER}/authorize` });

      await expect(service.endpoints()).rejects.toSatisfy(
        (error: unknown) =>
          ((error as HttpException).getResponse() as { code?: string }).code ===
          'OIDC_MISCONFIGURED',
      );
    });
  });
});
