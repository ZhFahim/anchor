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
  }

  let users: Map<string, UserRecord>;
  let refreshTokens: Map<string, RefreshTokenRecord>;
  let sessions: SessionService;

  const deleteChallenges = vi.fn(() => Promise.resolve({ count: 0 }));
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
      create: vi.fn(({ data }: { data: Omit<RefreshTokenRecord, 'id'> }) => {
        const record = { id: `rt-${refreshTokens.size + 1}`, ...data };
        refreshTokens.set(record.token, record);
        return Promise.resolve(record);
      }),
      deleteMany: vi.fn(
        ({
          where,
        }: {
          where: { token?: string; id?: string; userId?: string };
        }) => {
          let count = 0;
          for (const [token, record] of refreshTokens) {
            if (
              record.token === where.token ||
              record.id === where.id ||
              record.userId === where.userId
            ) {
              refreshTokens.delete(token);
              count++;
            }
          }
          return Promise.resolve({ count });
        },
      ),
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
  } as unknown as PrismaService;

  const sign = vi.fn<(payload: object) => string>(() => 'signed-access-token');

  const signedIn = async () => {
    users.set('u1', {
      id: 'u1',
      email: 'u1@example.com',
      status: 'active',
      sessionVersion: 0,
    });
    const { refresh_token } = await sessions.createTokens('u1');
    return refresh_token;
  };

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
    it('ends open access tokens, refresh tokens and sign-ins in progress', async () => {
      const first = await signedIn();
      const second = await sessions.createTokens('u1');

      await sessions.endAll(prisma, 'u1');

      expect(users.get('u1')!.sessionVersion).toBe(1);
      expect(refreshTokens.has(first)).toBe(false);
      expect(refreshTokens.has(second.refresh_token)).toBe(false);
      expect(deleteChallenges).toHaveBeenCalledWith({
        where: { userId: 'u1' },
      });
      await expect(sessions.refresh(first)).rejects.toThrow(
        UnauthorizedException,
      );
    });
  });
});
