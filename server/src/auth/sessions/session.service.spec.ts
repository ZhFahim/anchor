import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { UnauthorizedException } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { SessionService } from './session.service';
import { PrismaService } from '../../prisma/prisma.service';
import { REFRESH_TOKEN_REUSE_WINDOW_MS } from '../constants/auth.constants';

describe('SessionService', () => {
  interface UserRecord {
    id: string;
    email: string;
    status: 'active' | 'pending';
    sessionVersion: number;
  }

  interface RefreshTokenRecord {
    id: string;
    token: string;
    userId: string;
    expiresAt: Date;
    sessionId: string;
    providerSid: string | null;
    providerIdToken: string | null;
  }

  type Where = Record<string, unknown>;

  /** Equality on each field, plus `{ not: null }`. */
  const matches = (record: RefreshTokenRecord, where: Where) =>
    Object.entries(where).every(([field, wanted]) => {
      const value = record[field as keyof RefreshTokenRecord];
      if (typeof wanted === 'object' && wanted !== null && 'not' in wanted) {
        return value !== wanted.not;
      }
      return value === wanted;
    });

  let users: Map<string, UserRecord>;
  let refreshTokens: Map<string, RefreshTokenRecord>;
  let sessions: SessionService;

  const deleteChallenges = vi.fn(() => Promise.resolve({ count: 0 }));
  const deleteGrants = vi.fn(() => Promise.resolve({ count: 0 }));
  const deleteCodes = vi.fn(() => Promise.resolve({ count: 0 }));
  const prisma = {
    $transaction: vi.fn((run: (tx: unknown) => unknown) => run(prisma)),
    // The row lock: SELECT ... FROM "User" WHERE id = ${id} FOR UPDATE.
    $queryRaw: vi.fn((_sql: TemplateStringsArray, id: string) => {
      const user = users.get(id);
      return Promise.resolve(user ? [{ ...user }] : []);
    }),
    user: {
      update: vi.fn(
        ({
          where,
          data,
        }: {
          where: { id: string };
          data: { sessionVersion: { increment: number } };
        }) => {
          const user = users.get(where.id)!;
          user.sessionVersion += data.sessionVersion.increment;
          return Promise.resolve(user);
        },
      ),
    },
    refreshToken: {
      findUnique: vi.fn(({ where }: { where: { token: string } }) =>
        Promise.resolve(refreshTokens.get(where.token) ?? null),
      ),
      findFirst: vi.fn(({ where }: { where: Where }) =>
        Promise.resolve(
          [...refreshTokens.values()].find((r) => matches(r, where)) ?? null,
        ),
      ),
      findMany: vi.fn(({ where }: { where: Where }) =>
        Promise.resolve([
          ...new Map(
            [...refreshTokens.values()]
              .filter((r) => matches(r, where))
              .map((r) => [r.userId, { userId: r.userId }]),
          ).values(),
        ]),
      ),
      create: vi.fn(({ data }: { data: Omit<RefreshTokenRecord, 'id'> }) => {
        const record = { id: `rt-${refreshTokens.size + 1}`, ...data };
        refreshTokens.set(record.token, record);
        return Promise.resolve(record);
      }),
      deleteMany: vi.fn(({ where }: { where: Where }) => {
        let count = 0;
        for (const [token, record] of refreshTokens) {
          if (matches(record, where)) {
            refreshTokens.delete(token);
            count++;
          }
        }
        return Promise.resolve({ count });
      }),
      updateMany: vi.fn(
        ({
          where,
          data,
        }: {
          where: { id: string; expiresAt: { gt: Date } };
          data: Partial<RefreshTokenRecord>;
        }) => {
          let count = 0;
          for (const record of refreshTokens.values()) {
            if (
              record.id === where.id &&
              record.expiresAt > where.expiresAt.gt
            ) {
              Object.assign(record, data);
              count++;
            }
          }
          return Promise.resolve({ count });
        },
      ),
    },
    loginChallenge: { deleteMany: deleteChallenges },
    oAuthGrant: { deleteMany: deleteGrants },
    oAuthCode: { deleteMany: deleteCodes },
  } as unknown as PrismaService;

  const sign = vi.fn<(payload: object) => string>(() => 'signed-access-token');

  const addUser = (id: string) =>
    users.set(id, {
      id,
      email: `${id}@example.com`,
      status: 'active',
      sessionVersion: 0,
    });

  const signedIn = async (provider?: { sid?: string; idToken?: string }) => {
    if (!users.has('u1')) addUser('u1');
    const { refresh_token } = await sessions.createTokens('u1', provider);
    return refresh_token;
  };

  const sessionOf = (token: string) => refreshTokens.get(token)!.sessionId;

  beforeEach(() => {
    users = new Map();
    refreshTokens = new Map();
    sessions = new SessionService(prisma, { sign } as unknown as JwtService);
    vi.clearAllMocks();
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  describe('refresh', () => {
    it('rejects an unknown refresh token', async () => {
      await expect(sessions.refresh('nope')).rejects.toThrow(
        UnauthorizedException,
      );
    });

    it('rejects and deletes an expired refresh token', async () => {
      const token = await signedIn();
      refreshTokens.get(token)!.expiresAt = new Date(Date.now() - 1000);
      await expect(sessions.refresh(token)).rejects.toThrow(/expired/);
      expect(refreshTokens.has(token)).toBe(false);
    });

    it('signs the session version into the new access token', async () => {
      const token = await signedIn();
      users.get('u1')!.sessionVersion = 3;
      sign.mockClear();

      await sessions.refresh(token);

      expect(sign).toHaveBeenCalledWith(
        expect.objectContaining({ sub: 'u1', sv: 3 }),
      );
    });

    it('rejects tokens of users that became pending', async () => {
      const token = await signedIn();
      users.get('u1')!.status = 'pending';
      await expect(sessions.refresh(token)).rejects.toThrow(
        UnauthorizedException,
      );
    });

    it('rotates the token: the new one works, the old one only briefly', async () => {
      const oldToken = await signedIn();
      const result = await sessions.refresh(oldToken);

      expect(result.refresh_token).not.toBe(oldToken);
      expect(refreshTokens.has(result.refresh_token)).toBe(true);
      expect(
        refreshTokens.get(oldToken)!.expiresAt.getTime(),
      ).toBeLessThanOrEqual(Date.now() + REFRESH_TOKEN_REUSE_WINDOW_MS);
    });

    it('lets a client that missed the reply refresh again with the old token', async () => {
      const oldToken = await signedIn();
      const first = await sessions.refresh(oldToken);
      const reuseUntil = refreshTokens.get(oldToken)!.expiresAt;

      const second = await sessions.refresh(oldToken);

      expect(second.refresh_token).not.toBe(first.refresh_token);
      expect(refreshTokens.has(second.refresh_token)).toBe(true);
      expect(refreshTokens.get(oldToken)!.expiresAt).toEqual(reuseUntil);
    });

    it('rejects the old token once the reuse window has passed', async () => {
      const oldToken = await signedIn();
      await sessions.refresh(oldToken);

      vi.useFakeTimers({ toFake: ['Date'] });
      vi.setSystemTime(Date.now() + REFRESH_TOKEN_REUSE_WINDOW_MS + 1000);
      await expect(sessions.refresh(oldToken)).rejects.toThrow(/expired/);
    });
  });

  describe('endAll', () => {
    it('ends open access tokens, refresh tokens, sign-ins in progress and connected AI apps', async () => {
      const first = await signedIn();
      const second = await sessions.createTokens('u1');

      await sessions.endAll(prisma, 'u1');

      expect(users.get('u1')!.sessionVersion).toBe(1);
      expect(refreshTokens.has(first)).toBe(false);
      expect(refreshTokens.has(second.refresh_token)).toBe(false);
      expect(deleteChallenges).toHaveBeenCalledWith({
        where: { userId: 'u1' },
      });
      expect(deleteGrants).toHaveBeenCalledWith({ where: { userId: 'u1' } });
      expect(deleteCodes).toHaveBeenCalledWith({ where: { userId: 'u1' } });
      await expect(sessions.refresh(first)).rejects.toThrow(
        UnauthorizedException,
      );
    });
  });

  describe('sessions', () => {
    it('signs the session id into the access token', async () => {
      const token = await signedIn();

      expect(sign).toHaveBeenCalledWith(
        expect.objectContaining({ sid: sessionOf(token) }),
      );
    });

    it('gives every sign-in its own session', async () => {
      const first = await signedIn();
      const second = await signedIn();

      expect(sessionOf(first)).not.toBe(sessionOf(second));
    });

    it('keeps the session and its provider sign-in across a refresh', async () => {
      const token = await signedIn({ sid: 'idp-1', idToken: 'id-token' });

      const { refresh_token } = await sessions.refresh(token);

      expect(refreshTokens.get(refresh_token)).toMatchObject({
        sessionId: sessionOf(token),
        providerSid: 'idp-1',
        providerIdToken: 'id-token',
      });
    });

    it('finds the provider sign-in behind a session', async () => {
      const token = await signedIn({ sid: 'idp-1', idToken: 'id-token' });

      await expect(sessions.providerOf(sessionOf(token))).resolves.toEqual({
        sid: 'idp-1',
        idToken: 'id-token',
      });
      await expect(sessions.providerOf(undefined)).resolves.toBeUndefined();
    });
  });

  describe('revoke', () => {
    it('ends every token of the session and no other session', async () => {
      const oldToken = await signedIn();
      const { refresh_token: newToken } = await sessions.refresh(oldToken);
      const otherDevice = await signedIn();

      await sessions.revoke(newToken);

      expect(refreshTokens.has(oldToken)).toBe(false);
      expect(refreshTokens.has(newToken)).toBe(false);
      expect(refreshTokens.has(otherDevice)).toBe(true);
    });

    it('returns the provider sign-in to end', async () => {
      const token = await signedIn({ sid: 'idp-1', idToken: 'id-token' });

      await expect(sessions.revoke(token)).resolves.toEqual({
        sid: 'idp-1',
        idToken: 'id-token',
      });
    });

    it('returns nothing for a password session or an unknown token', async () => {
      const token = await signedIn();

      await expect(sessions.revoke(token)).resolves.toBeUndefined();
      await expect(sessions.revoke('nope')).resolves.toBeUndefined();
    });
  });

  describe('endProviderSessions', () => {
    it('ends the sessions of one provider sign-in', async () => {
      const ended = await signedIn({ sid: 'idp-1', idToken: 'a' });
      const otherSignIn = await signedIn({ sid: 'idp-2', idToken: 'b' });

      await expect(
        sessions.endProviderSessions({ sid: 'idp-1', userId: 'u1' }),
      ).resolves.toEqual(['u1']);

      expect(refreshTokens.has(ended)).toBe(false);
      expect(refreshTokens.has(otherSignIn)).toBe(true);
    });

    it('ends only provider sessions when the token names just the person', async () => {
      const fromProvider = await signedIn({ idToken: 'a' });
      const withPassword = await signedIn();

      await sessions.endProviderSessions({ userId: 'u1' });

      expect(refreshTokens.has(fromProvider)).toBe(false);
      expect(refreshTokens.has(withPassword)).toBe(true);
    });

    it("leaves another person's sessions alone", async () => {
      addUser('u2');
      const theirs = (await sessions.createTokens('u2', { idToken: 'b' }))
        .refresh_token;
      await signedIn({ idToken: 'a' });

      await sessions.endProviderSessions({ userId: 'u1' });

      expect(refreshTokens.has(theirs)).toBe(true);
    });

    it('ends nothing when the token names nobody', async () => {
      await signedIn({ sid: 'idp-1', idToken: 'a' });

      await expect(sessions.endProviderSessions({})).resolves.toEqual([]);
      expect(refreshTokens.size).toBe(1);
    });
  });
});
