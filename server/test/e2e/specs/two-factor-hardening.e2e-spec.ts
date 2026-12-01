import {
  afterAll,
  afterEach,
  beforeAll,
  beforeEach,
  describe,
  expect,
  it,
  vi,
} from 'vitest';
import request from 'supertest';
import { AuthService } from 'src/auth/auth.service';
import {
  Actor,
  Authenticator,
  bodyOf,
  createE2EApp,
  E2EApp,
  enableTotp,
  passwordLogin,
  type Tokens,
} from '../support';

interface Gate {
  challenge: string;
}

describe('two-factor edge cases', () => {
  let ctx: E2EApp;
  let admin: Actor;
  let user: Actor;

  beforeAll(async () => {
    ctx = await createE2EApp();
  });

  afterAll(async () => {
    await ctx.close();
  });

  beforeEach(async () => {
    vi.useFakeTimers({ toFake: ['Date'] });
    vi.setSystemTime(Date.now());
    await ctx.resetDb();
    admin = await ctx.registerUser('Admin');
    user = await ctx.registerUser('Person');
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  const me = (token: string) =>
    request(ctx.http)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${token}`);
  const tags = (token: string) =>
    request(ctx.http).get('/api/tags').set('Authorization', `Bearer ${token}`);

  const requireEveryone = async () => {
    await enableTotp(ctx, admin);
    await admin.http
      .patch('/api/admin/settings/two-factor')
      .send({ policy: 'everyone' })
      .expect(200);
  };

  describe('signing out everywhere', () => {
    it('ends open access tokens when an authenticator is turned on', async () => {
      const before = user.token;
      await me(before).expect(200);

      const { access_token } = await enableTotp(ctx, user);

      await me(before).expect(401);
      await tags(before).expect(401);
      await me(access_token).expect(200);
      await tags(access_token).expect(200);
    });

    it('ends open access tokens when an admin resets two-factor', async () => {
      const { access_token } = await enableTotp(ctx, user);
      await me(access_token).expect(200);

      await admin.http
        .post(`/api/admin/users/${user.id}/reset-2fa`)
        .expect(200);

      await me(access_token).expect(401);
      await tags(access_token).expect(401);
    });
  });

  describe('a refresh at the same moment as signing out everywhere', () => {
    const refresh = (refresh_token: string) =>
      request(ctx.http).post('/api/auth/refresh').send({ refresh_token });
    const realDelay = (ms: number) =>
      new Promise<void>((resolve) => setTimeout(resolve, ms));

    it('keeps no session alive when the reset lands between reading the token and the new pair', async () => {
      const session = bodyOf<Tokens>(
        await passwordLogin(ctx, user.email).expect(200),
      );
      const auth = ctx.get(AuthService);
      let reset: Promise<number> | undefined;
      const hook = vi
        .spyOn(auth, 'createTokenPair')
        .mockImplementationOnce(async (...args) => {
          // The refresh token has been read and found good; now the admin
          // resets. With the fix the reset waits for this refresh, so don't
          // wait for it forever here.
          reset = (async () =>
            (await admin.http.post(`/api/admin/users/${user.id}/reset-2fa`))
              .status)();
          await Promise.race([reset, realDelay(300)]);
          // The once-implementation is used up: this is the real one.
          return auth.createTokenPair(...args);
        });

      const res = await refresh(session.refresh_token);
      expect(hook).toHaveBeenCalled();
      expect(await reset).toBe(200);
      hook.mockRestore();

      // Whichever went first, nothing from before or during the reset works.
      if (res.status === 200) {
        const fresh = bodyOf<Tokens>(res);
        await me(fresh.access_token).expect(401);
        await tags(fresh.access_token).expect(401);
        await refresh(fresh.refresh_token).expect(401);
      } else {
        expect(res.status).toBe(401);
      }
      await me(session.access_token).expect(401);
      await refresh(session.refresh_token).expect(401);
      expect(
        await ctx.prisma.refreshToken.count({ where: { userId: user.id } }),
      ).toBe(0);
    });

    it('keeps no session alive when turning two-factor on lands between reading the token and the new pair', async () => {
      const session = bodyOf<Tokens>(
        await passwordLogin(ctx, user.email).expect(200),
      );
      const { secret } = bodyOf<{ secret: string }>(
        await user.http
          .post('/api/auth/2fa/setup')
          .send({ password: 'password-123' })
          .expect(200),
      );
      const code = new Authenticator(secret).current();
      const auth = ctx.get(AuthService);
      let enabled: Promise<{ status: number; body: unknown }> | undefined;
      const hook = vi
        .spyOn(auth, 'createTokenPair')
        .mockImplementationOnce(async (...args) => {
          // The refresh token has been read and found good; now the person
          // confirms the authenticator in another session. With the fix that
          // waits for this refresh, so don't wait for it forever here.
          enabled = (async () =>
            await user.http.post('/api/auth/2fa/enable').send({ code }))();
          await Promise.race([enabled, realDelay(300)]);
          // The once-implementation is used up: this is the real one.
          return auth.createTokenPair(...args);
        });

      const res = await refresh(session.refresh_token);
      expect(hook).toHaveBeenCalled();
      const confirmed = await enabled!;
      expect(confirmed.status).toBe(200);
      hook.mockRestore();

      // Whichever went first, nothing from before or during it works.
      if (res.status === 200) {
        const fresh = bodyOf<Tokens>(res);
        await me(fresh.access_token).expect(401);
        await tags(fresh.access_token).expect(401);
        await refresh(fresh.refresh_token).expect(401);
      } else {
        expect(res.status).toBe(401);
      }
      await me(session.access_token).expect(401);
      await refresh(session.refresh_token).expect(401);

      // Only the pair handed back by turning it on is left, and it works.
      const handedBack = bodyOf<Tokens>(confirmed);
      const left = await ctx.prisma.refreshToken.findMany({
        where: { userId: user.id },
        select: { token: true },
      });
      expect(left).toEqual([{ token: handedBack.refresh_token }]);
      await me(handedBack.access_token).expect(200);
    });

    it('turns down a refresh token issued before the sign-out', async () => {
      const session = bodyOf<Tokens>(
        await passwordLogin(ctx, user.email).expect(200),
      );
      // As if the sign-out had not reached this token.
      await ctx.prisma.user.update({
        where: { id: user.id },
        data: { sessionsRevokedAt: new Date(Date.now() + 1000) },
      });

      await refresh(session.refresh_token).expect(401);
    });

    it('keeps the reuse window for a client that missed the reply', async () => {
      const session = bodyOf<Tokens>(
        await passwordLogin(ctx, user.email).expect(200),
      );
      const first = bodyOf<Tokens>(
        await refresh(session.refresh_token).expect(200),
      );
      const second = bodyOf<Tokens>(
        await refresh(session.refresh_token).expect(200),
      );

      await me(first.access_token).expect(200);
      await me(second.access_token).expect(200);
      await refresh(second.refresh_token).expect(200);
    });
  });

  describe('replacing the authenticator', () => {
    it('accepts a recovery code instead of a code', async () => {
      const { recoveryCodes } = await enableTotp(ctx, user);

      const res = await user.http
        .post('/api/auth/2fa/setup')
        .send({ password: 'password-123', recoveryCode: recoveryCodes[0] })
        .expect(200);

      expect(bodyOf<{ secret: string }>(res).secret).toBeTruthy();
    });
  });

  describe('the enrollment gate', () => {
    it('does not let a second challenge get around a factor added since', async () => {
      await requireEveryone();
      const first = bodyOf<Gate>(
        await passwordLogin(ctx, user.email).expect(403),
      );
      const second = bodyOf<Gate>(
        await passwordLogin(ctx, user.email).expect(403),
      );

      const { secret } = bodyOf<{ secret: string }>(
        await request(ctx.http)
          .post('/api/auth/enroll/totp/setup')
          .send({ challenge: first.challenge })
          .expect(200),
      );
      await request(ctx.http)
        .post('/api/auth/enroll/totp/enable')
        .send({
          challenge: first.challenge,
          code: new Authenticator(secret).current(),
        })
        .expect(200);

      // The other challenge no longer works.
      await request(ctx.http)
        .post('/api/auth/enroll/totp/setup')
        .send({ challenge: second.challenge })
        .expect(401);
      await passwordLogin(ctx, user.email).expect(401);
    });
  });

  describe('simultaneous requests', () => {
    it('lets only one of two enable calls win', async () => {
      const setup = bodyOf<{ secret: string }>(
        await user.http
          .post('/api/auth/2fa/setup')
          .send({ password: 'password-123' })
          .expect(200),
      );
      const code = new Authenticator(setup.secret).current();

      const results = await Promise.all([
        user.http.post('/api/auth/2fa/enable').send({ code }),
        user.http.post('/api/auth/2fa/enable').send({ code }),
      ]);

      expect(results.map((res) => res.status).sort()).toEqual([200, 400]);
      const winner = results.find((res) => res.status === 200)!;
      const { recoveryCodes } = bodyOf<{ recoveryCodes: string[] }>(winner);
      expect(recoveryCodes).toHaveLength(10);
      const status = bodyOf<{ totp: { recoveryCodesRemaining: number } }>(
        await request(ctx.http)
          .get('/api/auth/2fa')
          .set(
            'Authorization',
            `Bearer ${bodyOf<{ access_token: string }>(winner).access_token}`,
          )
          .expect(200),
      );
      expect(status.totp.recoveryCodesRemaining).toBe(10);
    });
  });
});
