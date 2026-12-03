import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  allowInsecureRequests,
  authorizationCodeGrant,
  discovery,
  skipStateCheck,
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
  });

  describe('exchangeMobileCode (#118)', () => {
    it('redeems the app code against the mobile redirect URI with PKCE', async () => {
      configure('https://auth.example.com');

      await service.exchangeMobileCode('app-code', 'verifier-1');

      expect(authorizationCodeGrant).toHaveBeenCalledWith(
        expect.anything(),
        new URL('anchor://oidc/callback?code=app-code'),
        { expectedState: skipStateCheck, pkceCodeVerifier: 'verifier-1' },
      );
    });
  });
});
