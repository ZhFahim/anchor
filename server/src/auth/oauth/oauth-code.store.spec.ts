import { describe, expect, it, vi } from 'vitest';
import { createHash } from 'crypto';
import { OAuthCodeStore, PKCE } from './oauth-code.store';
import type { PrismaService } from '../../prisma/prisma.service';

const sha256 = (value: string) =>
  createHash('sha256').update(value).digest('hex');

type Row = Record<string, unknown> & { id: string; expiresAt: Date };

/**
 * The slice of Prisma the store uses, backed by Maps, so the store's logic
 * can be tested without a database. The real single-use guarantee across
 * replicas is covered end to end against Postgres.
 */
function fakePrisma() {
  const tables = {
    code: new Map<string, Row>(),
    consent: new Map<string, Row>(),
  };
  const track = <T>(name: string, fn: () => T): T => {
    calls[name] = (calls[name] ?? 0) + 1;
    return fn();
  };
  const calls: Record<string, number> = {};
  let lastDeleteCount: number | undefined;

  const table = (kind: 'code' | 'consent') => ({
    create: vi.fn(({ data }: { data: Row }) =>
      track(`${kind}.create`, () => {
        const row = { ...data };
        tables[kind].set(row.id, row);
        return Promise.resolve(row);
      }),
    ),
    findUnique: vi.fn(
      ({ where }: { where: { codeHash?: string; consentHash?: string } }) =>
        track(`${kind}.findUnique`, () => {
          const hash = where.codeHash ?? where.consentHash;
          const row = [...tables[kind].values()].find(
            (r) => r.codeHash === hash || r.consentHash === hash,
          );
          return Promise.resolve(row ?? null);
        }),
    ),
    deleteMany: vi.fn(({ where }: { where: Record<string, unknown> }) =>
      track(`${kind}.deleteMany`, () => {
        const forced = lastDeleteCount;
        lastDeleteCount = undefined;
        if (forced !== undefined) return Promise.resolve({ count: forced });
        let count = 0;
        for (const [id, row] of tables[kind]) {
          const byId = where.id === undefined || where.id === id;
          const notExpired =
            !(where.expiresAt as { gt?: Date } | undefined)?.gt ||
            row.expiresAt > (where.expiresAt as { gt: Date }).gt;
          const expired =
            !(where.expiresAt as { lt?: Date } | undefined)?.lt ||
            row.expiresAt < (where.expiresAt as { lt: Date }).lt;
          if (byId && notExpired && expired) {
            tables[kind].delete(id);
            count += 1;
          }
        }
        return Promise.resolve({ count });
      }),
    ),
  });

  const prisma = {
    oAuthCode: table('code'),
    oAuthConsent: table('consent'),
  } as unknown as PrismaService;

  return {
    prisma,
    calls,
    tables,
    /** Make the next deleteMany report this count (0 = another replica won). */
    nextDeleteCounts: (count: number) => {
      lastDeleteCount = count;
    },
  };
}

const codeInput = {
  userId: 'u1',
  clientId: 'c1',
  redirectUri: 'https://app/cb',
  codeChallenge: PKCE.challenge('verifier'),
  scope: 'read-only',
  expiresAt: Date.now() + 60_000,
};

describe('OAuthCodeStore', () => {
  it('stores a hash of the code, never the code itself', async () => {
    const db = fakePrisma();
    const store = new OAuthCodeStore(db.prisma);

    const { code } = await store.issue(codeInput);

    const row = [...db.tables.code.values()][0];
    expect(row.codeHash).toBe(sha256(code));
    expect(row.codeHash).not.toBe(code);
    expect(JSON.stringify(row)).not.toContain(code);
  });

  it('consumes a live code exactly once', async () => {
    const db = fakePrisma();
    const store = new OAuthCodeStore(db.prisma);
    const { code } = await store.issue(codeInput);

    const first = await store.consume(code);
    expect(first).toMatchObject({
      userId: 'u1',
      clientId: 'c1',
      scope: 'read-only',
    });
    // The row is gone, so a second attempt has nothing to find.
    expect(await store.consume(code)).toBeNull();
  });

  it('hands out nothing when another replica consumed the code first', async () => {
    const db = fakePrisma();
    const store = new OAuthCodeStore(db.prisma);
    const { code } = await store.issue(codeInput);
    db.nextDeleteCounts(0);

    expect(await store.consume(code)).toBeNull();
  });

  it('rejects an expired code without deleting it', async () => {
    const db = fakePrisma();
    const store = new OAuthCodeStore(db.prisma);
    const { code } = await store.issue({
      ...codeInput,
      expiresAt: Date.now() - 1,
    });

    const sweepsDuringIssue = db.calls['code.deleteMany'];

    expect(await store.consume(code)).toBeNull();
    // Rejected by the expiry check; nothing tried to delete it.
    expect(db.calls['code.deleteMany']).toBe(sweepsDuringIssue);
  });

  it('sweeps expired rows before issuing a new code', async () => {
    const db = fakePrisma();
    const store = new OAuthCodeStore(db.prisma);

    await store.issue(codeInput);

    expect(db.calls['code.deleteMany']).toBe(1);
    expect(db.calls['consent.deleteMany']).toBe(1);
  });

  it('stores and takes pending consent exactly once, by hash', async () => {
    const db = fakePrisma();
    const store = new OAuthCodeStore(db.prisma);
    const consentId = await store.storeConsent({
      userId: 'u1',
      clientId: 'c1',
      clientName: 'App',
      redirectUri: 'https://app/cb',
      codeChallenge: PKCE.challenge('v'),
      scope: 'read-write',
      state: 's1',
    });

    const row = [...db.tables.consent.values()][0];
    expect(row.consentHash).toBe(sha256(consentId));

    const rec = await store.takeConsent(consentId);
    expect(rec).toMatchObject({
      clientName: 'App',
      scope: 'read-write',
      state: 's1',
    });
    expect(await store.takeConsent(consentId)).toBeNull();
  });
});

describe('PKCE', () => {
  it('computes a deterministic base64url SHA-256 challenge', () => {
    const challenge = PKCE.challenge('verifier');
    expect(challenge).toBe(PKCE.challenge('verifier'));
    expect(challenge).not.toBe(PKCE.challenge('other'));
    // base64url of a 32-byte digest is 43 characters with no padding.
    expect(challenge).toMatch(/^[A-Za-z0-9_-]{43}$/);
  });
});
