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
import { randomUUID } from 'crypto';
import request from 'supertest';
import { SignJWT } from 'jose';
import { Configuration, type TokenEndpointResponse } from 'openid-client';
import { OidcClientService } from 'src/auth/oidc/oidc-client.service';
import { OidcConfigService } from 'src/auth/oidc/oidc-config.service';
import { OidcStateService } from 'src/auth/oidc/oidc-state.service';
import {
  Actor,
  bodyOf,
  createE2EApp,
  E2EApp,
  enableTotp,
  passwordLogin,
  type Tokens,
} from '../support';

const ISSUER = 'https://auth.e2e.test';
const CLIENT_ID = 'anchor';
const CLIENT_SECRET = 'client-secret-e2e';
const LOGOUT_EVENT = 'http://schemas.openid.net/event/backchannel-logout';

interface Refusal {
  code: string;
  challenge?: string;
  params?: Record<string, string>;
}

interface LogoutAnswer {
  providerSignOut?: { url: string; idTokenHint: string };
}

/**
 * Sign-out sync with the provider stubbed at its edges: discovery answers
 * with fixed metadata, the token and userinfo calls answer for one person,
 * and logout tokens are signed with the client secret.
 */
describe('signing out with the provider', () => {
  let ctx: E2EApp;
  let user: Actor;

  beforeAll(async () => {
    ctx = await createE2EApp();
  });

  afterAll(async () => {
    await ctx.close();
  });

  beforeEach(async () => {
    await ctx.resetDb();
    user = await ctx.registerUser('Person');
    await ctx.prisma.settings.createMany({
      data: [
        { key: 'oidc_enabled', value: 'true' },
        { key: 'oidc_provider_name', value: 'Keycloak' },
        { key: 'oidc_issuer_url', value: ISSUER },
        { key: 'oidc_client_id', value: CLIENT_ID },
        { key: 'oidc_client_secret', value: CLIENT_SECRET },
      ],
    });
    const client = ctx.get(OidcClientService);
    vi.spyOn(client, 'getConfiguration').mockResolvedValue(
      new Configuration(
        {
          issuer: ISSUER,
          authorization_endpoint: `${ISSUER}/auth`,
          token_endpoint: `${ISSUER}/token`,
          end_session_endpoint: `${ISSUER}/logout`,
        },
        CLIENT_ID,
        CLIENT_SECRET,
      ),
    );
    vi.spyOn(client, 'fetchUserInfo').mockResolvedValue({
      sub: 'sub-1',
      email: user.email,
      email_verified: true,
      name: 'Person',
    });
    providerAnswers('idp-session-1');
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  const turnSyncOn = () =>
    ctx.prisma.settings.create({
      data: { key: 'oidc_sync_sign_out', value: 'true' },
    });

  /** The provider's token answer for its sign-in `sid`. */
  const providerAnswers = (sid: string) => {
    const tokens = {
      access_token: 'idp-access-token',
      id_token: `id-token-${sid}`,
      claims: () => ({ sub: 'sub-1', sid, email: user.email }),
    } as unknown as TokenEndpointResponse;
    const client = ctx.get(OidcClientService);
    vi.spyOn(client, 'exchangeMobileCode').mockResolvedValue(tokens);
    vi.spyOn(client, 'exchangeCodeForTokens').mockResolvedValue(tokens);
  };

  const phoneSignIn = () =>
    request(ctx.http)
      .post('/api/auth/oidc/exchange/mobile-code')
      .send({ code: 'app-code', code_verifier: 'verifier' });

  const phoneSession = async (sid: string) => {
    providerAnswers(sid);
    return bodyOf<Tokens>(await phoneSignIn().expect(201));
  };

  const webSignIn = async () => {
    ctx.get(OidcStateService).storeState('state-1', 'verifier', '/notes');
    const callback = await request(ctx.http)
      .get('/api/auth/oidc/callback?code=idp-code&state=state-1')
      .expect(302);
    const code = new URL(callback.headers.location).searchParams.get('code');
    return request(ctx.http).post('/api/auth/oidc/exchange').send({ code });
  };

  const passwordSession = async () =>
    bodyOf<Tokens>(await passwordLogin(ctx, user.email).expect(200));

  const logout = (refreshToken: string) =>
    request(ctx.http)
      .post('/api/auth/logout')
      .send({ refreshToken })
      .expect(200);

  const isAlive = async (tokens: Tokens) => {
    const me = await request(ctx.http)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${tokens.access_token}`);
    const refreshed = await request(ctx.http)
      .post('/api/auth/refresh')
      .send({ refresh_token: tokens.refresh_token });
    expect(me.status === 200).toBe(refreshed.status === 200);
    return me.status === 200;
  };

  const logoutToken = (
    claims: Record<string, unknown>,
    secret = CLIENT_SECRET,
  ) =>
    new SignJWT({ events: { [LOGOUT_EVENT]: {} }, ...claims })
      .setProtectedHeader({ alg: 'HS256', typ: 'logout+jwt' })
      .setIssuer(ISSUER)
      .setAudience(CLIENT_ID)
      .setIssuedAt()
      .setJti(randomUUID())
      .sign(new TextEncoder().encode(secret));

  const backChannel = (logoutToken: string) =>
    request(ctx.http)
      .post('/api/auth/oidc/backchannel-logout')
      .type('form')
      .send({ logout_token: logoutToken });

  describe('signing out of Anchor', () => {
    it('ends that session at once and no other', async () => {
      const fromProvider = await phoneSession('idp-session-1');
      const withPassword = await passwordSession();

      await logout(fromProvider.refresh_token);

      expect(await isAlive(fromProvider)).toBe(false);
      expect(await isAlive(withPassword)).toBe(true);
    });

    it('leaves the provider alone while sync is off', async () => {
      const session = await phoneSession('idp-session-1');

      expect((await logout(session.refresh_token)).body).toEqual({});
    });

    it('sends the browser to the provider while sync is on', async () => {
      await turnSyncOn();
      const session = await phoneSession('idp-session-1');

      const { providerSignOut } = bodyOf<LogoutAnswer>(
        await logout(session.refresh_token),
      );

      expect(providerSignOut?.idTokenHint).toBe('id-token-idp-session-1');
      const url = new URL(providerSignOut!.url);
      expect(`${url.origin}${url.pathname}`).toBe(`${ISSUER}/logout`);
      expect(Object.fromEntries(url.searchParams)).toMatchObject({
        id_token_hint: 'id-token-idp-session-1',
        post_logout_redirect_uri: ctx
          .get(OidcConfigService)
          .getOidcCallbackUrl(),
        client_id: CLIENT_ID,
        state: 'signed-out',
      });
    });

    it('keeps the provider sign-in through the two-factor step', async () => {
      await turnSyncOn();
      const { authenticator } = await enableTotp(ctx, user);
      const refusal = bodyOf<Refusal>(await webSignIn());
      expect(refusal.code).toBe('TWO_FACTOR_REQUIRED');

      const session = bodyOf<Tokens>(
        await request(ctx.http)
          .post('/api/auth/login/2fa')
          .send({
            challenge: refusal.challenge,
            code: authenticator.next(),
          })
          .expect(200),
      );

      const answer = bodyOf<LogoutAnswer>(await logout(session.refresh_token));
      expect(answer.providerSignOut?.idTokenHint).toBe(
        'id-token-idp-session-1',
      );
    });

    it('has nothing to end for a password session', async () => {
      await turnSyncOn();
      const session = await passwordSession();

      expect((await logout(session.refresh_token)).body).toEqual({});
    });

    it('lands back on the sign-in page after the provider', async () => {
      const res = await request(ctx.http)
        .get('/api/auth/oidc/callback?state=signed-out')
        .expect(302);

      expect(res.headers.location).toBe(
        `${ctx.get(OidcConfigService).getAppUrl()}/login`,
      );
    });
  });

  describe('signing out at the provider', () => {
    it('is turned down while sync is off', async () => {
      const session = await phoneSession('idp-session-1');

      const res = await backChannel(
        await logoutToken({ sub: 'sub-1', sid: 'idp-session-1' }),
      );

      expect(res.status).toBe(400);
      expect(bodyOf<Refusal>(res).code).toBe('OIDC_SIGN_OUT_SYNC_OFF');
      expect(await isAlive(session)).toBe(true);
    });

    it('ends the sessions of the sign-in it names', async () => {
      await turnSyncOn();
      const first = await phoneSession('idp-session-1');
      const second = await phoneSession('idp-session-2');
      const withPassword = await passwordSession();

      const res = await backChannel(
        await logoutToken({ sub: 'sub-1', sid: 'idp-session-1' }),
      );

      expect(res.status).toBe(200);
      expect(res.headers['cache-control']).toBe('no-store');
      expect(await isAlive(first)).toBe(false);
      expect(await isAlive(second)).toBe(true);
      expect(await isAlive(withPassword)).toBe(true);
    });

    it('ends every provider session of the person when it names no sign-in', async () => {
      await turnSyncOn();
      const first = await phoneSession('idp-session-1');
      const second = await phoneSession('idp-session-2');
      const withPassword = await passwordSession();

      await backChannel(await logoutToken({ sub: 'sub-1' })).expect(200);

      expect(await isAlive(first)).toBe(false);
      expect(await isAlive(second)).toBe(false);
      expect(await isAlive(withPassword)).toBe(true);
    });

    it('turns down a token signed with another secret', async () => {
      await turnSyncOn();
      const session = await phoneSession('idp-session-1');

      const res = await backChannel(
        await logoutToken({ sub: 'sub-1' }, 'guessed-secret'),
      );

      expect(res.status).toBe(400);
      expect(bodyOf<Refusal>(res).code).toBe('OIDC_LOGOUT_TOKEN_INVALID');
      expect(await isAlive(session)).toBe(true);
    });

    it('answers yes for a person Anchor does not know', async () => {
      await turnSyncOn();

      await backChannel(await logoutToken({ sub: 'someone-else' })).expect(200);
    });
  });
});
