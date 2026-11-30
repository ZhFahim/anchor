import { describe, it, expect, vi } from 'vitest';
import { OAuthKeysService } from './oauth-keys.service';

type SettingsPrisma = {
  settings: {
    findUnique: ReturnType<typeof vi.fn>;
    upsert: ReturnType<typeof vi.fn>;
  };
};

describe('OAuthKeysService', () => {
  const makePrisma = (): SettingsPrisma => {
    const findUnique = vi.fn().mockResolvedValue(null);
    const upsert = vi.fn().mockResolvedValue({});
    return { settings: { findUnique, upsert } };
  };

  const service = (prisma: SettingsPrisma) =>
    new OAuthKeysService(
      prisma as never,
      {
        appUrl: 'https://notes.example.com',
      } as never,
      { publicUrl: undefined } as never,
    );

  it('issues and verifies a scope-bound RS256 access token', async () => {
    const prisma = makePrisma();
    const svc = service(prisma);

    const token = await svc.signAccessToken({
      sub: 'u1',
      clientId: 'c1',
      scope: 'read-write',
    });
    expect(token).toBeTruthy();

    const claims = await svc.verifyAccessToken(token);
    expect(claims).toEqual({ sub: 'u1', clientId: 'c1', scope: 'read-write' });
  });

  it('rejects a non-token string', async () => {
    const prisma = makePrisma();
    const svc = service(prisma);
    expect(await svc.verifyAccessToken('not-a-jwt')).toBeNull();
  });

  it('reuses keys persisted in settings instead of regenerating', async () => {
    const prisma = makePrisma();
    const svc = service(prisma);
    const token = await svc.signAccessToken({
      sub: 'u1',
      clientId: 'c1',
      scope: 'read-only',
    });

    // Read the value that was persisted on first use.
    const calls = prisma.settings.upsert.mock.calls as unknown as Array<
      [{ create: { value: string } }]
    >;
    const storedValue = calls[0][0].create.value;
    expect(storedValue).toBeTruthy();

    // A second instance loading the persisted keys verifies the same token.
    prisma.settings.findUnique.mockResolvedValue({ value: storedValue });
    const svc2 = service(prisma);
    const claims = await svc2.verifyAccessToken(token);
    expect(claims?.sub).toBe('u1');
  });

  it('exposes a public JWK for the jwks.json document', async () => {
    const prisma = makePrisma();
    const svc = service(prisma);
    await svc.signAccessToken({
      sub: 'u1',
      clientId: 'c1',
      scope: 'read-only',
    });
    const jwk = await svc.publicJwk();
    expect(jwk.kty).toBe('RSA');
    expect(jwk.kid).toBeTruthy();
  });
});
