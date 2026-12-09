import { describe, it, expect, vi } from 'vitest';
import {
  SignJWT,
  calculateJwkThumbprint,
  exportJWK,
  generateKeyPair,
} from 'jose';
import { Prisma } from '../../generated/prisma/client';
import { OAuthKeysService } from './oauth-keys.service';

type SettingsPrisma = {
  settings: {
    findUnique: ReturnType<typeof vi.fn>;
    create: ReturnType<typeof vi.fn>;
    updateMany: ReturnType<typeof vi.fn>;
  };
};

const uniqueViolation = () =>
  new Prisma.PrismaClientKnownRequestError('Unique constraint failed', {
    code: 'P2002',
    clientVersion: 'test',
  });

describe('OAuthKeysService', () => {
  const makePrisma = (): SettingsPrisma => {
    const findUnique = vi.fn().mockResolvedValue(null);
    const create = vi.fn().mockResolvedValue({});
    const updateMany = vi.fn().mockResolvedValue({ count: 1 });
    return { settings: { findUnique, create, updateMany } };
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
    const calls = prisma.settings.create.mock.calls as unknown as Array<
      [{ data: { value: string } }]
    >;
    const storedValue = calls[0][0].data.value;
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

  /** A keypair as another instance would have stored it. */
  const storedByAnotherInstance = async () => {
    const { publicKey, privateKey } = await generateKeyPair('RS256', {
      extractable: true,
    });
    const publicJwk = await exportJWK(publicKey);
    const privateJwk = await exportJWK(privateKey);
    return {
      kid: await calculateJwkThumbprint(publicJwk, 'sha256'),
      publicJwk,
      privateJwk,
      privateKey,
    };
  };

  it('uses the keys another instance stored when it loses the create race', async () => {
    const other = await storedByAnotherInstance();

    // This instance also found no keys, then lost the create.
    const prisma = makePrisma();
    prisma.settings.findUnique
      .mockResolvedValueOnce(null)
      .mockResolvedValue({ value: JSON.stringify(other) });
    prisma.settings.create.mockRejectedValue(uniqueViolation());

    const svc = service(prisma);
    expect((await svc.publicJwk()).kid).toBe(other.kid);

    // A token the other instance signed is one this instance accepts.
    const token = await new SignJWT({ client_id: 'c1', scope: 'read-only' })
      .setProtectedHeader({ alg: 'RS256', typ: 'at+jwt', kid: other.kid })
      .setSubject('u1')
      .setIssuer('https://notes.example.com')
      .setIssuedAt()
      .setExpirationTime('15m')
      .sign(other.privateKey);
    expect(await svc.verifyAccessToken(token)).toMatchObject({ sub: 'u1' });
  });

  it('replaces unreadable stored keys only when nobody replaced them first', async () => {
    const other = await storedByAnotherInstance();
    const prisma = makePrisma();
    prisma.settings.findUnique
      // The unreadable row this instance read...
      .mockResolvedValueOnce({ value: 'not json' })
      // ...and the row another instance put there in the meantime.
      .mockResolvedValue({ value: JSON.stringify(other) });
    // Its own replacement matched nothing: the value it compared against
    // is already gone.
    prisma.settings.updateMany.mockResolvedValue({ count: 0 });

    const svc = service(prisma);
    expect((await svc.publicJwk()).kid).toBe(other.kid);
  });

  it('replaces unreadable stored keys when its replacement is the one that lands', async () => {
    const prisma = makePrisma();
    prisma.settings.findUnique.mockResolvedValue({ value: 'not json' });
    prisma.settings.updateMany.mockResolvedValue({ count: 1 });

    const svc = service(prisma);
    const token = await svc.signAccessToken({
      sub: 'u1',
      clientId: 'c1',
      scope: 'read-only',
    });

    // It replaced the unreadable row by comparing against the exact value.
    const [[args]] = prisma.settings.updateMany.mock.calls as unknown as Array<
      [{ where: { key: string; value: string } }]
    >;
    expect(args.where).toEqual({ key: 'oauth_jwks', value: 'not json' });
    expect(await svc.verifyAccessToken(token)).toMatchObject({ sub: 'u1' });
  });
});
