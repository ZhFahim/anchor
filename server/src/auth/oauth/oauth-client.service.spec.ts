import { describe, it, expect, vi } from 'vitest';
import { OAuthClientService } from './oauth-client.service';

type CreatedClient = {
  clientId: string;
  clientSecret: string | null;
  name: string;
  redirectUris: string[];
  scopes: string[];
  isConfidential: boolean;
};

describe('OAuthClientService', () => {
  const makePrisma = () => {
    const created: CreatedClient[] = [];
    const create = vi.fn((args: { data: CreatedClient }) => {
      created.push(args.data);
      return Promise.resolve({ id: 'id-1', ...args.data });
    });
    const findUnique = vi.fn();
    const prisma = { oAuthClient: { create, findUnique } };
    return { prisma, created, findUnique };
  };

  it('registers a confidential client and returns its secret once', async () => {
    const { prisma, created } = makePrisma();
    const service = new OAuthClientService(prisma as never);
    const out = await service.register({
      redirect_uris: ['https://app/cb'],
      client_name: 'App',
      scope: 'read-write',
    });
    expect(out.client_id).toMatch(/^anchor-oauth_/);
    expect(out.client_secret).toBeTruthy();
    expect(out.token_endpoint_auth_method).toBe('client_secret_post');
    expect(out.scope).toBe('read-write');
    // The stored secret must be hashed, not the plaintext we return.
    expect(created[0].clientSecret).not.toBe(out.client_secret);
    expect(created[0].clientSecret).toMatch(/^[0-9a-f]{64}$/);
  });

  it('registers a public (PKCE) client with no secret', async () => {
    const { prisma } = makePrisma();
    const service = new OAuthClientService(prisma as never);
    const out = await service.register({
      redirect_uris: ['https://app/cb'],
      token_endpoint_auth_method: 'none',
    });
    expect(out.client_secret).toBeUndefined();
    expect(out.token_endpoint_auth_method).toBe('none');
  });

  it('validates a confidential client only with the matching secret', async () => {
    const { prisma, created, findUnique } = makePrisma();
    const service = new OAuthClientService(prisma as never);
    const registered = await service.register({
      redirect_uris: ['https://app/cb'],
    });

    findUnique.mockResolvedValue({
      clientId: registered.client_id,
      clientSecret: created[0].clientSecret,
      isConfidential: true,
    });
    expect(
      await service.validateCredentials(
        registered.client_id,
        registered.client_secret,
      ),
    ).toBeTruthy();
    expect(
      await service.validateCredentials(registered.client_id, 'wrong'),
    ).toBeNull();
  });

  it('rejects an unknown client', async () => {
    const { prisma, findUnique } = makePrisma();
    const service = new OAuthClientService(prisma as never);
    findUnique.mockResolvedValue(null);
    expect(await service.validateCredentials('nope')).toBeNull();
  });
});
