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
import type { TokenEndpointResponse } from 'openid-client';
import { OidcClientService } from 'src/auth/oidc/oidc-client.service';
import { OidcStateService } from 'src/auth/oidc/oidc-state.service';
import {
  Actor,
  Authenticator,
  bodyOf,
  createE2EApp,
  E2EApp,
  enableTotp,
  type Tokens,
} from '../support';

interface Refusal {
  code: string;
  challenge?: string;
  methods?: { totp: boolean };
}

/**
 * Signing in through the provider, with the provider itself stubbed: the
 * state is seeded as /initiate would, and the token and userinfo calls
 * answer for whoever `signInAs` names.
 */
describe('two-factor when signing in through OIDC', () => {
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
    await ctx.prisma.settings.createMany({
      data: [
        { key: 'oidc_enabled', value: 'true' },
        { key: 'oidc_provider_name', value: 'Pocket ID' },
        { key: 'oidc_issuer_url', value: 'https://auth.e2e.test' },
        { key: 'oidc_client_id', value: 'anchor' },
      ],
    });
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.useRealTimers();
  });

  const signInAs = (
    email: string,
    sub = `sub-${email}`,
    emailVerified = true,
  ) => {
    const client = ctx.get(OidcClientService);
    const tokens = {
      access_token: 'idp-access-token',
      claims: () => ({ sub, email }),
    } as unknown as TokenEndpointResponse;
    vi.spyOn(client, 'exchangeCodeForTokens').mockResolvedValue(tokens);
    vi.spyOn(client, 'exchangeMobileCode').mockResolvedValue(tokens);
    vi.spyOn(client, 'fetchUserInfo').mockResolvedValue({
      sub,
      email,
      email_verified: emailVerified,
      name: 'Signed In',
    });
  };

  const webSignIn = async () => {
    ctx.get(OidcStateService).storeState('state-1', 'verifier', '/notes/abc');
    const callback = await request(ctx.http)
      .get('/api/auth/oidc/callback?code=idp-code&state=state-1')
      .expect(302);
    const location = new URL(callback.headers.location);
    const code = location.searchParams.get('code');
    expect(code, location.toString()).toBeTruthy();
    expect(location.searchParams.get('redirect')).toBe('/notes/abc');
    return request(ctx.http).post('/api/auth/oidc/exchange').send({ code });
  };

  const phoneSignIn = () =>
    request(ctx.http)
      .post('/api/auth/oidc/exchange/mobile-code')
      .send({ code: 'app-code', code_verifier: 'verifier' });

  const refreshTokensOf = (userId: string) =>
    ctx.prisma.refreshToken.count({ where: { userId } });

  describe('an account with an authenticator, linked by email', () => {
    let authenticator: Authenticator;

    beforeEach(async () => {
      ({ authenticator } = await enableTotp(ctx, user));
      await ctx.prisma.refreshToken.deleteMany({ where: { userId: user.id } });
      signInAs(user.email);
    });

    it('asks the web app for the code instead of handing out a session', async () => {
      const res = await webSignIn();

      expect(res.status).toBe(401);
      const body = bodyOf<Refusal & Partial<Tokens>>(res);
      expect(body.code).toBe('TWO_FACTOR_REQUIRED');
      expect(body.challenge).toEqual(expect.any(String));
      expect(body.access_token).toBeUndefined();
      expect(await refreshTokensOf(user.id)).toBe(0);

      const session = bodyOf<Tokens>(
        await request(ctx.http)
          .post('/api/auth/login/2fa')
          .send({ challenge: body.challenge, code: authenticator.next() })
          .expect(200),
      );
      await request(ctx.http)
        .get('/api/auth/me')
        .set('Authorization', `Bearer ${session.access_token}`)
        .expect(200);
    });

    it('asks the phone app for the code instead of handing out a session', async () => {
      const res = await phoneSignIn();

      expect(res.status).toBe(401);
      const body = bodyOf<Refusal & Partial<Tokens>>(res);
      expect(body.code).toBe('TWO_FACTOR_REQUIRED');
      expect(body.challenge).toEqual(expect.any(String));
      expect(body.access_token).toBeUndefined();
      expect(await refreshTokensOf(user.id)).toBe(0);

      await request(ctx.http)
        .post('/api/auth/login/2fa')
        .send({ challenge: body.challenge, code: authenticator.next() })
        .expect(200);
    });

    it('still asks for the code once password sign-in is turned off', async () => {
      await ctx.prisma.settings.create({
        data: { key: 'oidc_disable_internal_auth', value: 'true' },
      });

      const body = bodyOf<Refusal>(await phoneSignIn().expect(401));
      expect(body.code).toBe('TWO_FACTOR_REQUIRED');
      await request(ctx.http)
        .post('/api/auth/login/2fa')
        .send({ challenge: body.challenge, code: authenticator.next() })
        .expect(200);
    });

    it('asks again on the next sign-in, once the provider link exists', async () => {
      await phoneSignIn().expect(401);
      const linked = await ctx.prisma.user.findUniqueOrThrow({
        where: { id: user.id },
        select: { oidcSubject: true },
      });
      expect(linked.oidcSubject).toBe(`sub-${user.email}`);

      const again = bodyOf<Refusal>(await phoneSignIn().expect(401));
      expect(again.code).toBe('TWO_FACTOR_REQUIRED');
    });
  });

  describe('when an admin requires two-factor', () => {
    beforeEach(async () => {
      await enableTotp(ctx, admin);
      await admin.http
        .patch('/api/admin/settings/two-factor')
        .send({ policy: 'everyone' })
        .expect(200);
    });

    it('sends a password account without a factor to the setup gate', async () => {
      await ctx.prisma.refreshToken.deleteMany({ where: { userId: user.id } });
      signInAs(user.email);

      for (const res of [await webSignIn(), await phoneSignIn()]) {
        expect(res.status).toBe(403);
        const body = bodyOf<Refusal>(res);
        expect(body.code).toBe('TWO_FACTOR_SETUP_REQUIRED');
        expect(body.challenge).toEqual(expect.any(String));
        expect(body.methods).toEqual({ totp: true });
      }
      expect(await refreshTokensOf(user.id)).toBe(0);
    });

    it('leaves an account that only signs in through the provider alone', async () => {
      signInAs('sso@e2e.test', 'sub-sso');

      const web = bodyOf<Tokens & { redirectUrl: string }>(
        await webSignIn().then((res) => {
          expect(res.status).toBe(201);
          return res;
        }),
      );
      expect(web.access_token).toEqual(expect.any(String));
      expect(web.redirectUrl).toBe('/notes/abc');
      await phoneSignIn().expect(201);
    });
  });

  it('signs an account without a second step straight in', async () => {
    signInAs(user.email);

    const web = bodyOf<Tokens & { redirectUrl: string; user: { id: string } }>(
      await webSignIn().then((res) => {
        expect(res.status).toBe(201);
        return res;
      }),
    );
    expect(web.user.id).toBe(user.id);
    expect(web.redirectUrl).toBe('/notes/abc');
    await request(ctx.http)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${web.access_token}`)
      .expect(200);

    const phone = bodyOf<Tokens>(await phoneSignIn().expect(201));
    expect(phone.refresh_token).toEqual(expect.any(String));
  });

  it('links an existing account only when the provider verified the email', async () => {
    signInAs(user.email, `sub-${user.email}`, false);

    const refused = await phoneSignIn().expect(409);
    expect(bodyOf<Refusal>(refused).code).toBe('OIDC_EMAIL_UNVERIFIED');
    const stored = await ctx.prisma.user.findUniqueOrThrow({
      where: { id: user.id },
      select: { oidcSubject: true },
    });
    expect(stored.oidcSubject).toBeNull();

    vi.restoreAllMocks();
    signInAs(user.email);
    await phoneSignIn().expect(201);
  });

  it('uses the one-time code up even when it led to a challenge', async () => {
    await enableTotp(ctx, user);
    signInAs(user.email);
    ctx.get(OidcStateService).storeState('state-1', 'verifier', '/');
    const callback = await request(ctx.http)
      .get('/api/auth/oidc/callback?code=idp-code&state=state-1')
      .expect(302);
    const code = new URL(callback.headers.location).searchParams.get('code');

    await request(ctx.http)
      .post('/api/auth/oidc/exchange')
      .send({ code })
      .expect(401);
    const second = await request(ctx.http)
      .post('/api/auth/oidc/exchange')
      .send({ code })
      .expect(400);
    expect(bodyOf<Refusal>(second).code).toBe('OIDC_LOGIN_CODE_INVALID');
  });
});
