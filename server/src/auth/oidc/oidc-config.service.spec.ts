import { beforeEach, describe, expect, it, vi } from 'vitest';
import { Logger } from '@nestjs/common';
import { OidcConfigService } from './oidc-config.service';

describe('OidcConfigService issuer normalization (#250)', () => {
  let service: OidcConfigService;

  beforeEach(() => {
    vi.spyOn(Logger.prototype, 'warn').mockImplementation(() => {});
    const prismaSettings = { findMany: vi.fn(() => Promise.resolve([])) };
    service = new OidcConfigService(
      { get: vi.fn(() => undefined) } as never,
      prismaSettings as never,
      { appUrl: 'https://notes.example.com' } as never,
    );
    vi.clearAllMocks();
  });

  it('trims surrounding whitespace from the env issuer URL', async () => {
    const configService = {
      get: vi.fn((key: string) =>
        key === 'OIDC_ISSUER_URL'
          ? ' https://auth.example.com/application/o/anchor/ '
          : key === 'OIDC_CLIENT_ID'
            ? 'anchor-client'
            : key === 'OIDC_ENABLED'
              ? 'true'
              : undefined,
      ),
    };

    service = new OidcConfigService(
      configService as never,
      { settings: { findMany: vi.fn(() => Promise.resolve([])) } } as never,
      { appUrl: 'https://notes.example.com' } as never,
    );

    const config = await service.getConfig();

    expect(config.issuerUrl).toBe(
      'https://auth.example.com/application/o/anchor/',
    );
  });

  it('trims surrounding whitespace from a database issuer URL', async () => {
    const rows = [
      { key: 'oidc_enabled', value: 'true' },
      {
        key: 'oidc_issuer_url',
        value: ' https://auth.example.com ',
      },
      { key: 'oidc_client_id', value: 'anchor-client' },
    ];
    const configService = {
      get: vi.fn(() => undefined),
    };

    service = new OidcConfigService(
      configService as never,
      {
        settings: { findMany: vi.fn(() => Promise.resolve(rows)) },
      } as never,
      { appUrl: 'https://notes.example.com' } as never,
    );

    const config = await service.getConfig();

    expect(config.issuerUrl).toBe('https://auth.example.com');
  });
});
