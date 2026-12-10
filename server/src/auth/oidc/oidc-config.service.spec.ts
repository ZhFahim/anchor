import { beforeEach, describe, expect, it, vi } from 'vitest';
import { Logger } from '@nestjs/common';
import { OidcConfigService } from './oidc-config.service';

describe('OidcConfigService issuer normalization (#250)', () => {
  let service: OidcConfigService;

  /** An env-backed config with the given values. */
  const fromEnv = (values: Record<string, string | undefined>) =>
    new OidcConfigService(
      { get: vi.fn((key: string) => values[key]) } as never,
      { settings: { findMany: vi.fn(() => Promise.resolve([])) } } as never,
      { appUrl: 'https://notes.example.com' } as never,
    );

  /** A database-backed config with the given rows. */
  const fromDb = (rows: { key: string; value: string }[]) =>
    new OidcConfigService(
      { get: vi.fn(() => undefined) } as never,
      { settings: { findMany: vi.fn(() => Promise.resolve(rows)) } } as never,
      { appUrl: 'https://notes.example.com' } as never,
    );

  beforeEach(() => {
    vi.spyOn(Logger.prototype, 'warn').mockImplementation(() => {});
  });

  it('trims surrounding whitespace from the env issuer URL', async () => {
    service = fromEnv({
      OIDC_ENABLED: 'true',
      OIDC_ISSUER_URL: ' https://auth.example.com/application/o/anchor/ ',
      OIDC_CLIENT_ID: 'anchor-client',
    });

    const config = await service.getConfig();

    expect(config.issuerUrl).toBe(
      'https://auth.example.com/application/o/anchor/',
    );
  });

  it('treats a whitespace-only env issuer URL as not configured', async () => {
    service = fromEnv({
      OIDC_ENABLED: 'true',
      OIDC_ISSUER_URL: '   ',
      OIDC_CLIENT_ID: 'anchor-client',
    });

    const config = await service.getConfig();

    expect(config.enabled).toBe(false);
  });

  it('trims surrounding whitespace from a database issuer URL', async () => {
    service = fromDb([
      { key: 'oidc_enabled', value: 'true' },
      { key: 'oidc_issuer_url', value: ' https://auth.example.com ' },
      { key: 'oidc_client_id', value: 'anchor-client' },
    ]);

    const config = await service.getConfig();

    expect(config.issuerUrl).toBe('https://auth.example.com');
  });

  it('treats a whitespace-only database issuer URL as not configured', async () => {
    service = fromDb([
      { key: 'oidc_enabled', value: 'true' },
      { key: 'oidc_issuer_url', value: '   ' },
      { key: 'oidc_client_id', value: 'anchor-client' },
    ]);

    const config = await service.getConfig();

    expect(config.enabled).toBe(false);
  });

  describe('sign-out sync', () => {
    const configured = {
      OIDC_ENABLED: 'true',
      OIDC_ISSUER_URL: 'https://auth.example.com',
      OIDC_CLIENT_ID: 'anchor-client',
    };
    const rows = [
      { key: 'oidc_enabled', value: 'true' },
      { key: 'oidc_issuer_url', value: 'https://auth.example.com' },
      { key: 'oidc_client_id', value: 'anchor-client' },
    ];

    it('is off unless the admin turns it on', async () => {
      expect((await fromEnv(configured).getConfig()).syncSignOut).toBe(false);
      expect((await fromDb(rows).getConfig()).syncSignOut).toBe(false);
    });

    it('turns on from the environment', async () => {
      service = fromEnv({ ...configured, OIDC_SYNC_SIGN_OUT: 'true' });

      expect((await service.getConfig()).syncSignOut).toBe(true);
    });

    it('turns on from the admin settings', async () => {
      service = fromDb([...rows, { key: 'oidc_sync_sign_out', value: 'true' }]);

      expect((await service.getConfig()).syncSignOut).toBe(true);
    });

    it('shows the admin the back-channel logout URL', async () => {
      const settings = await fromDb(rows).getOidcSettings();

      expect(settings.backChannelLogoutUrl).toBe(
        'https://notes.example.com/api/auth/oidc/backchannel-logout',
      );
    });
  });
});
