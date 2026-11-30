import { describe, it, expect } from 'vitest';
import { OAuthMetadataService } from './oauth-metadata.service';

describe('OAuthMetadataService', () => {
  const service = new OAuthMetadataService(
    {
      appUrl: 'https://notes.example.com',
    } as never,
    { publicUrl: undefined } as never,
  );

  it('advertises only endpoints that exist', () => {
    const m = service.serverMetadata();
    expect(m.issuer).toBe('https://notes.example.com');
    expect(m.authorization_endpoint).toBe(
      'https://notes.example.com/api/oauth/authorize',
    );
    expect(m.token_endpoint).toBe('https://notes.example.com/api/oauth/token');
    expect(m.jwks_uri).toBe('https://notes.example.com/.well-known/jwks.json');
    expect(m.registration_endpoint).toBe(
      'https://notes.example.com/api/oauth/register',
    );
    expect(m.revocation_endpoint).toBe(
      'https://notes.example.com/api/oauth/revoke',
    );
  });

  it('enforces OAuth 2.1 requirements (PKCE)', () => {
    const m = service.serverMetadata();
    expect(m.require_pkce).toBe(true);
    expect(m.code_challenge_methods_supported).toEqual(['S256']);
    expect(m.grant_types_supported).toEqual([
      'authorization_code',
      'refresh_token',
    ]);
    expect(m.token_endpoint_auth_methods_supported).toEqual([
      'client_secret_post',
      'none',
    ]);
  });

  it('exposes PAT-scope-derived OAuth scopes and bearer resource metadata', () => {
    expect(service.serverMetadata().scopes_supported).toEqual([
      'read-only',
      'read-write',
    ]);
    const resource = service.resourceMetadata();
    expect(resource.resource).toBe('https://notes.example.com');
    expect(resource.authorization_servers).toEqual([
      'https://notes.example.com',
    ]);
    expect(resource.bearer_methods_supported).toEqual(['header']);
  });
});
