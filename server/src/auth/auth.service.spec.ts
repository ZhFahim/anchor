import { beforeEach, describe, expect, it, vi } from 'vitest';
import {
  BadRequestException,
  ConflictException,
  ForbiddenException,
  UnauthorizedException,
} from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import * as bcrypt from 'bcrypt';
import { AuthService } from './auth.service';
import { PrismaService } from '../prisma/prisma.service';
import { SettingsService } from '../settings/settings.service';
import { OidcConfigService } from './oidc/oidc-config.service';
import { UserDeletionService } from '../users/user-deletion.service';
import { TwoFactorService } from './two-factor/two-factor.service';
import { REFRESH_TOKEN_REUSE_WINDOW_MS } from './constants/auth.constants';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';

/**
 * AuthService against in-memory user/refresh-token stores with real bcrypt.
 * Covers registration modes, login failure modes, refresh-token rotation,
 * and password changes.
 */
describe('AuthService', () => {
  interface UserRecord {
    id: string;
    email: string;
    password: string | null;
    name: string;
    profileImage: string | null;
    isAdmin: boolean;
    status: 'active' | 'pending';
    apiToken: string | null;
    sessionVersion: number;
    sessionsRevokedAt: Date | null;
    createdAt: Date;
    updatedAt: Date;
  }

  interface RefreshTokenRecord {
    id: string;
    token: string;
    userId: string;
    expiresAt: Date;
    createdAt: Date;
  }

  let users: Map<string, UserRecord>; // by id
  let refreshTokens: Map<string, RefreshTokenRecord>; // by token
  let registrationMode: 'open' | 'review' | 'disabled';
  let isProviderOnly: boolean;
  let service: AuthService;

  // Cost 4 keeps the suite fast; production uses 10 via the service itself.
  const passwordHash = bcrypt.hashSync('correct horse', 4);

  const addUser = (overrides: Partial<UserRecord> & { id: string }) => {
    const user: UserRecord = {
      email: `${overrides.id}@example.com`,
      password: passwordHash,
      name: 'Test User',
      profileImage: null,
      isAdmin: false,
      status: 'active',
      apiToken: null,
      sessionVersion: 0,
      sessionsRevokedAt: null,
      createdAt: new Date(),
      updatedAt: new Date(),
      ...overrides,
    };
    users.set(user.id, user);
    return user;
  };

  interface UserWhere {
    id?: string;
    email?: string;
    apiToken?: string;
  }

  const findUser = (where: UserWhere) =>
    [...users.values()].find(
      (u) =>
        (where.id === undefined || u.id === where.id) &&
        (where.email === undefined || u.email === where.email) &&
        (where.apiToken === undefined || u.apiToken === where.apiToken),
    ) ?? null;

  const prisma = {
    // One client stands in for the transaction's.
    $transaction: vi.fn((run: (tx: unknown) => unknown) => run(prisma)),
    // The row lock: SELECT ... FROM "User" WHERE id = ${id} FOR UPDATE.
    $queryRaw: vi.fn((_sql: TemplateStringsArray, id: string) => {
      const user = users.get(id);
      return Promise.resolve(
        user
          ? [
              {
                sessionVersion: user.sessionVersion,
                sessionsRevokedAt: user.sessionsRevokedAt,
              },
            ]
          : [],
      );
    }),
    user: {
      findUnique: vi.fn(({ where }: { where: UserWhere }) =>
        Promise.resolve(findUser(where)),
      ),
      count: vi.fn(({ where }: { where?: Partial<UserRecord> } = {}) =>
        Promise.resolve(
          [...users.values()].filter(
            (u) => where?.isAdmin === undefined || u.isAdmin === where.isAdmin,
          ).length,
        ),
      ),
      create: vi.fn(
        ({
          data,
          select,
        }: {
          data: Partial<UserRecord> & { email: string };
          select?: Record<string, boolean>;
        }) => {
          const user = addUser({
            id: `user-${users.size + 1}`,
            ...data,
          });
          // Honor `select` like Prisma does — the caller must not see
          // unselected fields (e.g. the password hash).
          if (!select) return Promise.resolve(user);
          return Promise.resolve(
            Object.fromEntries(
              Object.keys(select)
                .filter((key) => select[key])
                .map((key) => [key, user[key as keyof UserRecord]]),
            ),
          );
        },
      ),
      update: vi.fn(
        ({
          where,
          data,
        }: {
          where: { id: string };
          data: Partial<UserRecord>;
        }) => {
          const user = users.get(where.id)!;
          Object.assign(user, data);
          return Promise.resolve(user);
        },
      ),
    },
    refreshToken: {
      findUnique: vi.fn(({ where }: { where: { token: string } }) => {
        const stored = refreshTokens.get(where.token);
        if (!stored) return Promise.resolve(null);
        return Promise.resolve({ ...stored, user: users.get(stored.userId) });
      }),
      create: vi.fn(({ data }: { data: Omit<RefreshTokenRecord, 'id'> }) => {
        const record = { id: `rt-${refreshTokens.size + 1}`, ...data };
        refreshTokens.set(record.token, record);
        return Promise.resolve(record);
      }),
      deleteMany: vi.fn(
        ({ where }: { where: { token?: string; id?: string } }) => {
          let count = 0;
          for (const [token, record] of refreshTokens) {
            if (record.token === where.token || record.id === where.id) {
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
  } as unknown as PrismaService;

  const sign = vi.fn<(payload: object) => string>(() => 'signed-access-token');
  const jwtService = { sign } as unknown as JwtService;

  const settingsService = {
    getRegistrationMode: vi.fn(() => Promise.resolve(registrationMode)),
  } as unknown as SettingsService;

  const oidcConfigService = {
    getPublicConfig: vi.fn(() =>
      Promise.resolve({
        enabled: true,
        providerName: 'Pocket ID',
        disableInternalAuth: isProviderOnly,
      }),
    ),
  } as unknown as OidcConfigService;

  const userDeletionService = {
    deleteUser: vi.fn(() => Promise.resolve()),
  };
  const twoFactor = {
    gateForPasswordLogin: vi.fn().mockResolvedValue(undefined),
    mustEnrollNewUser: vi.fn().mockResolvedValue(false),
  } as unknown as TwoFactorService;

  const storageConfig = {
    root: '/data',
    uploadsDir: '/data/uploads',
    profilesDir: '/data/uploads/profiles',
    attachmentsDir: '/data/uploads/attachments',
  };

  beforeEach(() => {
    users = new Map();
    refreshTokens = new Map();
    registrationMode = 'open';
    isProviderOnly = false;
    service = new AuthService(
      prisma,
      jwtService,
      settingsService,
      oidcConfigService,
      userDeletionService as unknown as UserDeletionService,
      twoFactor,
      storageConfig,
    );
    vi.clearAllMocks();
  });

  describe('register', () => {
    const dto = {
      email: 'new@example.com',
      password: 'pw-123456',
      name: 'New',
    };

    it('is forbidden when registration is disabled', async () => {
      registrationMode = 'disabled';
      await expect(service.register(dto)).rejects.toThrow(ForbiddenException);
    });

    it('is forbidden when only provider sign-in is allowed', async () => {
      isProviderOnly = true;
      await expect(service.register(dto)).rejects.toThrow(
        coded(
          new ForbiddenException(
            'Email and password sign-up is turned off. Sign up with Pocket ID.',
          ),
          ErrorCode.PASSWORD_SIGN_UP_DISABLED,
          { provider: 'Pocket ID' },
        ),
      );
      expect(users.size).toBe(0);
    });

    it('rejects an already-registered email', async () => {
      addUser({ id: 'u1', email: dto.email });
      await expect(service.register(dto)).rejects.toThrow(ConflictException);
    });

    it('makes the first user an admin and returns tokens', async () => {
      const result = await service.register(dto);
      expect(result.user.isAdmin).toBe(true);
      expect(result).toHaveProperty('access_token', 'signed-access-token');
      expect(result).toHaveProperty('refresh_token');
    });

    it('does not make later users admins', async () => {
      addUser({ id: 'admin', isAdmin: true });
      const result = await service.register(dto);
      expect(result.user.isAdmin).toBe(false);
    });

    it('still promotes the next registrant when users exist but no admin does', async () => {
      addUser({ id: 'u1', isAdmin: false });
      addUser({ id: 'u2', isAdmin: false });
      const result = await service.register(dto);
      expect(result.user.isAdmin).toBe(true);
    });

    it('does not leak the password hash in the register response', async () => {
      const result = await service.register(dto);
      expect(result.user).not.toHaveProperty('password');
    });

    it('creates pending users without tokens in review mode', async () => {
      addUser({ id: 'admin', isAdmin: true });
      registrationMode = 'review';
      const result = await service.register(dto);
      expect(result.user.status).toBe('pending');
      expect(result).not.toHaveProperty('access_token');
      expect(result).toHaveProperty('message');
    });

    it('never stores the plaintext password', async () => {
      await service.register(dto);
      const stored = findUser({ email: dto.email })!;
      expect(stored.password).not.toBe(dto.password);
      expect(await bcrypt.compare(dto.password, stored.password!)).toBe(true);
    });
  });

  describe('getMe', () => {
    it('says a person with a password has one, without sending it', async () => {
      addUser({ id: 'u1' });
      const me = await service.getMe({ id: 'u1', name: 'Test User' });
      expect(me).toEqual({ id: 'u1', name: 'Test User', hasPassword: true });
    });

    it('says a person who signs in with a provider has none', async () => {
      addUser({ id: 'u1', password: null });
      const me = await service.getMe({ id: 'u1' });
      expect(me.hasPassword).toBe(false);
    });
  });

  describe('login', () => {
    it('rejects an unknown email', async () => {
      await expect(
        service.login({ email: 'nobody@example.com', password: 'x' }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('rejects password login for OIDC-only accounts', async () => {
      addUser({ id: 'u1', password: null });
      await expect(
        service.login({ email: 'u1@example.com', password: 'anything' }),
      ).rejects.toThrow(/OIDC/);
    });

    it('is forbidden when only provider sign-in is allowed', async () => {
      addUser({ id: 'u1' });
      isProviderOnly = true;
      await expect(
        service.login({ email: 'u1@example.com', password: 'correct horse' }),
      ).rejects.toThrow(
        coded(
          new ForbiddenException(
            'Email and password sign-in is turned off. Sign in with Pocket ID.',
          ),
          ErrorCode.PASSWORD_SIGN_IN_DISABLED,
          { provider: 'Pocket ID' },
        ),
      );
    });

    it('rejects a wrong password', async () => {
      addUser({ id: 'u1' });
      await expect(
        service.login({ email: 'u1@example.com', password: 'wrong' }),
      ).rejects.toThrow(UnauthorizedException);
    });

    it('rejects pending accounts even with valid credentials', async () => {
      addUser({ id: 'u1', status: 'pending' });
      await expect(
        service.login({ email: 'u1@example.com', password: 'correct horse' }),
      ).rejects.toThrow(ForbiddenException);
    });

    it('returns tokens and a user object without the password hash', async () => {
      addUser({ id: 'u1' });
      const result = await service.login({
        email: 'u1@example.com',
        password: 'correct horse',
      });
      expect(result.access_token).toBe('signed-access-token');
      expect(refreshTokens.has(result.refresh_token)).toBe(true);
      expect(result.user).not.toHaveProperty('password');
    });
  });

  describe('refreshTokens', () => {
    const loginAndGetRefreshToken = async () => {
      addUser({ id: 'u1' });
      const { refresh_token } = await service.login({
        email: 'u1@example.com',
        password: 'correct horse',
      });
      return refresh_token;
    };

    it('rejects an unknown refresh token', async () => {
      await expect(service.refreshTokens('nope')).rejects.toThrow(
        UnauthorizedException,
      );
    });

    it('rejects and deletes an expired refresh token', async () => {
      const token = await loginAndGetRefreshToken();
      refreshTokens.get(token)!.expiresAt = new Date(Date.now() - 1000);
      await expect(service.refreshTokens(token)).rejects.toThrow(/expired/);
      expect(refreshTokens.has(token)).toBe(false);
    });

    it('rejects and deletes a token created before a sign-out everywhere', async () => {
      const token = await loginAndGetRefreshToken();
      users.get('u1')!.sessionsRevokedAt = new Date(Date.now() + 1000);
      sign.mockClear();

      await expect(service.refreshTokens(token)).rejects.toThrow(
        UnauthorizedException,
      );
      expect(refreshTokens.has(token)).toBe(false);
      expect(sign).not.toHaveBeenCalled();
    });

    it('signs the session version into the new access token', async () => {
      const token = await loginAndGetRefreshToken();
      users.get('u1')!.sessionVersion = 3;
      sign.mockClear();

      await service.refreshTokens(token);

      expect(sign).toHaveBeenCalledWith(
        expect.objectContaining({ sub: 'u1', sv: 3 }),
      );
    });

    it('rejects tokens of users that became pending', async () => {
      const token = await loginAndGetRefreshToken();
      users.get('u1')!.status = 'pending';
      await expect(service.refreshTokens(token)).rejects.toThrow(
        UnauthorizedException,
      );
    });

    it('rotates the token: the new one works, the old one only briefly', async () => {
      const oldToken = await loginAndGetRefreshToken();
      const result = await service.refreshTokens(oldToken);

      expect(result.refresh_token).not.toBe(oldToken);
      expect(refreshTokens.has(result.refresh_token)).toBe(true);
      expect(
        refreshTokens.get(oldToken)!.expiresAt.getTime(),
      ).toBeLessThanOrEqual(Date.now() + REFRESH_TOKEN_REUSE_WINDOW_MS);
    });

    it('lets a client that missed the reply refresh again with the old token', async () => {
      const oldToken = await loginAndGetRefreshToken();
      const first = await service.refreshTokens(oldToken);
      const reuseUntil = refreshTokens.get(oldToken)!.expiresAt;

      const second = await service.refreshTokens(oldToken);

      expect(second.refresh_token).not.toBe(first.refresh_token);
      expect(refreshTokens.has(second.refresh_token)).toBe(true);
      expect(refreshTokens.get(oldToken)!.expiresAt).toEqual(reuseUntil);
    });

    it('rejects the old token once the reuse window has passed', async () => {
      const oldToken = await loginAndGetRefreshToken();
      await service.refreshTokens(oldToken);

      vi.useFakeTimers({ toFake: ['Date'] });
      try {
        vi.setSystemTime(Date.now() + REFRESH_TOKEN_REUSE_WINDOW_MS + 1000);
        await expect(service.refreshTokens(oldToken)).rejects.toThrow(
          /expired/,
        );
      } finally {
        vi.useRealTimers();
      }
    });
  });

  describe('deleteAccount', () => {
    it('deletes with the right password', async () => {
      addUser({ id: 'u1' });

      await service.deleteAccount('u1', 'correct horse');

      expect(userDeletionService.deleteUser).toHaveBeenCalledWith('u1');
    });

    it.each([['wrong'], [undefined], ['']])(
      'keeps the account with the password %s',
      async (password) => {
        addUser({ id: 'u1' });

        await expect(service.deleteAccount('u1', password)).rejects.toThrow(
          coded(
            new ForbiddenException('Current password is incorrect'),
            ErrorCode.CURRENT_PASSWORD_INCORRECT,
          ),
        );
        expect(userDeletionService.deleteUser).not.toHaveBeenCalled();
      },
    );

    it('needs no password when the account has none', async () => {
      addUser({ id: 'u1', password: null });

      await service.deleteAccount('u1');

      expect(userDeletionService.deleteUser).toHaveBeenCalledWith('u1');
    });

    it('keeps the only admin while other people use the server', async () => {
      addUser({ id: 'admin', isAdmin: true });
      addUser({ id: 'u1' });

      await expect(
        service.deleteAccount('admin', 'correct horse'),
      ).rejects.toBeInstanceOf(ConflictException);
      expect(userDeletionService.deleteUser).not.toHaveBeenCalled();
    });

    it('lets an admin go when another admin stays', async () => {
      addUser({ id: 'admin', isAdmin: true });
      addUser({ id: 'other', isAdmin: true });

      await service.deleteAccount('admin', 'correct horse');

      expect(userDeletionService.deleteUser).toHaveBeenCalledWith('admin');
    });

    it('lets the only person on the server go', async () => {
      addUser({ id: 'admin', isAdmin: true });

      await service.deleteAccount('admin', 'correct horse');

      expect(userDeletionService.deleteUser).toHaveBeenCalledWith('admin');
    });
  });

  describe('changePassword', () => {
    it('rejects a wrong current password', async () => {
      addUser({ id: 'u1' });
      await expect(
        service.changePassword('u1', {
          currentPassword: 'wrong',
          newPassword: 'brand new pw',
        }),
      ).rejects.toThrow(ForbiddenException);
    });

    it('rejects reusing the current password', async () => {
      addUser({ id: 'u1' });
      await expect(
        service.changePassword('u1', {
          currentPassword: 'correct horse',
          newPassword: 'correct horse',
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('is unavailable for OIDC accounts', async () => {
      addUser({ id: 'u1', password: null });
      await expect(
        service.changePassword('u1', {
          currentPassword: 'x',
          newPassword: 'y',
        }),
      ).rejects.toThrow(BadRequestException);
    });

    it('stores the new password hashed', async () => {
      addUser({ id: 'u1' });
      await service.changePassword('u1', {
        currentPassword: 'correct horse',
        newPassword: 'brand new pw',
      });
      const stored = users.get('u1')!;
      expect(stored.password).not.toBe('brand new pw');
      expect(await bcrypt.compare('brand new pw', stored.password!)).toBe(true);
    });
  });
});
