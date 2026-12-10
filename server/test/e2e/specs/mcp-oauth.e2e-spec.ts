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
import {
  Actor,
  allowMcp,
  apiTokenOf,
  approve,
  authorizationParams,
  bodyOf,
  connectApp,
  createE2EApp,
  E2EApp,
  McpApp,
  MCP_REDIRECT_URI,
  newPkce,
  redeem,
  refresh,
  registerApp,
  tokenRequest,
  type OAuthTokensOnWire,
} from '../support';

interface OAuthFailure {
  error: string;
  error_description: string;
}

interface GrantOnWire {
  id: string;
  access: string;
  appName: string;
  createdAt: string;
  lastUsedAt: string | null;
}

const MINUTE_MS = 60_000;
const DAY_MS = 24 * 60 * MINUTE_MS;

describe('signing an AI app in (OAuth)', () => {
  let ctx: E2EApp;
  let person: Actor;
  const apps: McpApp[] = [];

  const connect = async (token: string) => {
    const app = await McpApp.connect(ctx, token);
    apps.push(app);
    return app;
  };

  const mcpStatus = async (token: string) =>
    (
      await request(ctx.http)
        .post('/api/mcp')
        .set('Authorization', `Bearer ${token}`)
        .set('Accept', 'application/json, text/event-stream')
        .send({ jsonrpc: '2.0', id: 1, method: 'ping' })
    ).status;

  const grantsOf = async (actor: Actor) =>
    bodyOf<GrantOnWire[]>(
      await actor.http.get('/api/oauth/grants').expect(200),
    );

  const failureOf = (res: { body: unknown }) => bodyOf<OAuthFailure>(res).error;

  beforeAll(async () => {
    ctx = await createE2EApp();
  });

  afterAll(async () => {
    await ctx.close();
  });

  beforeEach(async () => {
    await Promise.all(apps.splice(0).map((app) => app.close()));
    await ctx.resetDb();
    person = await ctx.registerUser('Person');
    await allowMcp(ctx);
  });

  afterEach(() => {
    vi.useRealTimers();
  });

  describe('discovery', () => {
    it('describes the sign-in server', async () => {
      const res = await request(ctx.http)
        .get('/.well-known/oauth-authorization-server')
        .expect(200);
      expect(res.body).toMatchObject({
        issuer: 'http://localhost:3000',
        authorization_endpoint: 'http://localhost:3000/oauth/authorize',
        token_endpoint: 'http://localhost:3000/api/oauth/token',
        registration_endpoint: 'http://localhost:3000/api/oauth/register',
        revocation_endpoint: 'http://localhost:3000/api/oauth/revoke',
        response_types_supported: ['code'],
        grant_types_supported: ['authorization_code', 'refresh_token'],
        code_challenge_methods_supported: ['S256'],
        scopes_supported: ['notes:read', 'notes:write'],
        authorization_response_iss_parameter_supported: true,
      });
    });

    it.each([
      '/.well-known/oauth-protected-resource',
      '/.well-known/oauth-protected-resource/api/mcp',
    ])('describes the notes endpoint at %s', async (path) => {
      const res = await request(ctx.http).get(path).expect(200);
      expect(res.body).toMatchObject({
        resource: 'http://localhost:3000/api/mcp',
        authorization_servers: ['http://localhost:3000'],
        scopes_supported: ['notes:read', 'notes:write'],
        bearer_methods_supported: ['header'],
      });
    });
  });

  describe('registering an app', () => {
    it('registers a public app', async () => {
      const app = await registerApp(ctx, {
        client_name: '  Claude\n‮Desktop  ',
        redirect_uris: [MCP_REDIRECT_URI, MCP_REDIRECT_URI, 'cursor://cb'],
      });
      expect(app).toMatchObject({
        client_name: 'Claude Desktop',
        redirect_uris: [MCP_REDIRECT_URI, 'cursor://cb'],
        token_endpoint_auth_method: 'none',
        grant_types: ['authorization_code', 'refresh_token'],
        response_types: ['code'],
      });
      expect(app.client_id).toBeTruthy();
      expect(app.client_secret).toBeUndefined();
    });

    it('gives a secret only to an app that asks to use one', async () => {
      const app = await registerApp(ctx, {
        token_endpoint_auth_method: 'client_secret_basic',
      });
      expect(app.client_secret).toBeTruthy();
      const stored = await ctx.prisma.oAuthClient.findUniqueOrThrow({
        where: { id: app.client_id },
      });
      expect(stored.secretHash).not.toBe(app.client_secret);
    });

    it.each([
      ['no return address', {}, 'invalid_redirect_uri'],
      ['an empty list', { redirect_uris: [] }, 'invalid_redirect_uri'],
      [
        'a script address',
        { redirect_uris: ['javascript:alert(1)'] },
        'invalid_redirect_uri',
      ],
      [
        'an address with a fragment',
        { redirect_uris: ['https://app.example.com/cb#x'] },
        'invalid_redirect_uri',
      ],
      [
        'an unknown way to sign in',
        {
          redirect_uris: [MCP_REDIRECT_URI],
          token_endpoint_auth_method: 'private_key_jwt',
        },
        'invalid_client_metadata',
      ],
    ])('refuses %s', async (_name, metadata, error) => {
      const res = await request(ctx.http)
        .post('/api/oauth/register')
        .send(metadata)
        .expect(400);
      expect(failureOf(res)).toBe(error);
    });

    it('keeps only the newest apps nobody has allowed yet', async () => {
      const allowed = await registerApp(ctx);
      const pkce = newPkce();
      const code = await approve(person, allowed, pkce);
      await redeem(ctx, allowed, pkce, code).expect(200);

      const oldest = await registerApp(ctx);
      for (let i = 1; i < 100; i++) await registerApp(ctx);
      expect(await ctx.prisma.oAuthClient.count()).toBe(101);

      const newest = await registerApp(ctx);
      expect(await ctx.prisma.oAuthClient.count()).toBe(101);
      const ids = (await ctx.prisma.oAuthClient.findMany()).map(
        (client) => client.id,
      );
      expect(ids).not.toContain(oldest.client_id);
      expect(ids).toContain(newest.client_id);
      expect(ids).toContain(allowed.client_id);
    });
  });

  describe('the approval page', () => {
    it('tells the person which app is asking and where it returns to', async () => {
      const app = await registerApp(ctx);
      const res = await person.http
        .get('/api/oauth/authorization')
        .query(authorizationParams(app, newPkce()))
        .expect(200);
      expect(res.body).toEqual({
        appName: 'Test App',
        returnsTo: '127.0.0.1',
        canEdit: true,
      });

      const readOnly = await person.http
        .get('/api/oauth/authorization')
        .query(authorizationParams(app, newPkce(), { scope: 'notes:read' }))
        .expect(200);
      expect(bodyOf<{ canEdit: boolean }>(readOnly).canEdit).toBe(false);
    });

    it('accepts any port for an app on this computer', async () => {
      const app = await registerApp(ctx);
      await person.http
        .get('/api/oauth/authorization')
        .query(
          authorizationParams(app, newPkce(), {
            redirect_uri: 'http://127.0.0.1:51234/callback',
          }),
        )
        .expect(200);
    });

    it.each([
      ['an unknown app', { client_id: 'nobody' }],
      ['another return address', { redirect_uri: 'https://evil.test/cb' }],
      ['a response type other than code', { response_type: 'token' }],
      ['no PKCE challenge', { code_challenge: '' }],
      ['a plain PKCE challenge', { code_challenge_method: 'plain' }],
    ])('refuses %s', async (_name, change) => {
      const app = await registerApp(ctx);
      const params = authorizationParams(app, newPkce(), change);
      const shown = await person.http
        .get('/api/oauth/authorization')
        .query(params)
        .expect(400);
      expect(bodyOf<{ code: string }>(shown).code).toBe(
        'OAUTH_REQUEST_INVALID',
      );
      await person.http
        .post('/api/oauth/authorization')
        .send({ ...params, isAllowed: true })
        .expect(400);
      expect(await ctx.prisma.oAuthCode.count()).toBe(0);
    });

    it('needs a signed-in person, not an API token', async () => {
      const app = await registerApp(ctx);
      const params = authorizationParams(app, newPkce());
      await request(ctx.http)
        .post('/api/oauth/authorization')
        .send({ ...params, isAllowed: true })
        .expect(401);
      await request(ctx.http)
        .post('/api/oauth/authorization')
        .set('Authorization', `Bearer ${await apiTokenOf(person)}`)
        .send({ ...params, isAllowed: true })
        .expect(401);
      expect(await ctx.prisma.oAuthCode.count()).toBe(0);
    });

    it('sends the app back with a refusal when the person says no', async () => {
      const app = await registerApp(ctx);
      const res = await person.http
        .post('/api/oauth/authorization')
        .send({ ...authorizationParams(app, newPkce()), isAllowed: false })
        .expect(200);
      const back = new URL(bodyOf<{ redirectTo: string }>(res).redirectTo);
      expect(`${back.origin}${back.pathname}`).toBe(MCP_REDIRECT_URI);
      expect(Object.fromEntries(back.searchParams)).toEqual({
        error: 'access_denied',
        state: 'state-1',
        iss: 'http://localhost:3000',
      });
      expect(await ctx.prisma.oAuthCode.count()).toBe(0);
    });

    it('sends the app back with a code, the state and the issuer', async () => {
      const app = await registerApp(ctx);
      const res = await person.http
        .post('/api/oauth/authorization')
        .send({ ...authorizationParams(app, newPkce()), isAllowed: true })
        .expect(200);
      const back = new URL(bodyOf<{ redirectTo: string }>(res).redirectTo);
      expect(back.searchParams.get('code')).toBeTruthy();
      expect(back.searchParams.get('state')).toBe('state-1');
      expect(back.searchParams.get('iss')).toBe('http://localhost:3000');
    });
  });

  describe('tokens', () => {
    it('signs an app in and lets it work with the notes', async () => {
      const { tokens } = await connectApp(ctx, person);
      expect(tokens).toMatchObject({
        token_type: 'Bearer',
        expires_in: 3600,
        scope: 'notes:read notes:write',
      });
      expect(tokens.access_token).toMatch(/^anchor_at_/);
      expect(tokens.refresh_token).toMatch(/^anchor_rt_/);

      const app = await connect(tokens.access_token);
      await app.run('create_note', { title: 'From the app', body: 'hello' });
      const notes = await person.notes.list();
      expect(notes.map((note) => note.title)).toEqual(['From the app']);
    });

    it('answers the token request with no-store and stores only hashes', async () => {
      const registered = await registerApp(ctx);
      const pkce = newPkce();
      const code = await approve(person, registered, pkce);
      const res = await redeem(ctx, registered, pkce, code).expect(200);
      expect(res.headers['cache-control']).toBe('no-store');

      const tokens = bodyOf<OAuthTokensOnWire>(res);
      const stored = JSON.stringify(await ctx.prisma.oAuthGrant.findMany());
      expect(stored).not.toContain(tokens.access_token);
      expect(stored).not.toContain(tokens.refresh_token);
    });

    it('takes the request as JSON too', async () => {
      const registered = await registerApp(ctx);
      const pkce = newPkce();
      const code = await approve(person, registered, pkce);
      await request(ctx.http)
        .post('/api/oauth/token')
        .send({
          grant_type: 'authorization_code',
          client_id: registered.client_id,
          code,
          redirect_uri: MCP_REDIRECT_URI,
          code_verifier: pkce.verifier,
        })
        .expect(200);
    });

    it('gives read-only access when the person chooses it', async () => {
      const { tokens } = await connectApp(ctx, person, { access: 'readOnly' });
      expect(tokens.scope).toBe('notes:read');
      const app = await connect(tokens.access_token);
      expect(await app.run('search_notes')).toBe('No notes found.');
      const write = await app.call('create_note', { title: 'New' });
      expect(write.isError).toBe(true);
      expect(await person.notes.list()).toHaveLength(0);
    });

    it('never gives more than the app asked for', async () => {
      const { tokens } = await connectApp(
        ctx,
        person,
        { access: 'readWrite' },
        { scope: 'notes:read' },
      );
      expect(tokens.scope).toBe('notes:read');
      const app = await connect(tokens.access_token);
      expect((await app.call('create_note', { title: 'New' })).isError).toBe(
        true,
      );
    });

    it('spends a code on its first use, right or wrong', async () => {
      const registered = await registerApp(ctx);
      const pkce = newPkce();
      const code = await approve(person, registered, pkce);
      await redeem(ctx, registered, pkce, code).expect(200);
      const again = await redeem(ctx, registered, pkce, code).expect(400);
      expect(failureOf(again)).toBe('invalid_grant');

      const second = await approve(person, registered, pkce);
      await redeem(ctx, registered, newPkce(), second).expect(400);
      await redeem(ctx, registered, pkce, second).expect(400);
    });

    it('gives one grant when a code is redeemed twice at once', async () => {
      const registered = await registerApp(ctx);
      const pkce = newPkce();
      const code = await approve(person, registered, pkce);
      const results = await Promise.all([
        redeem(ctx, registered, pkce, code),
        redeem(ctx, registered, pkce, code),
      ]);
      expect(results.map((res) => res.status).sort()).toEqual([200, 400]);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(1);
    });

    it('refuses a code from another app, address or time', async () => {
      const registered = await registerApp(ctx);
      const other = await registerApp(ctx);
      const pkce = newPkce();

      const forOther = await approve(person, registered, pkce);
      await redeem(ctx, other, pkce, forOther).expect(400);

      const otherAddress = await approve(person, registered, pkce);
      await tokenRequest(ctx, {
        grant_type: 'authorization_code',
        client_id: registered.client_id,
        code: otherAddress,
        redirect_uri: 'http://127.0.0.1:9/callback',
        code_verifier: pkce.verifier,
      }).expect(400);

      const late = await approve(person, registered, pkce);
      vi.useFakeTimers({ toFake: ['Date'] });
      vi.setSystemTime(Date.now() + 6 * MINUTE_MS);
      await redeem(ctx, registered, pkce, late).expect(400);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(0);
    });

    it('explains a request it cannot use', async () => {
      const registered = await registerApp(ctx);
      const password = await tokenRequest(ctx, {
        grant_type: 'password',
        client_id: registered.client_id,
      }).expect(400);
      expect(failureOf(password)).toBe('unsupported_grant_type');

      const unknown = await tokenRequest(ctx, {
        grant_type: 'refresh_token',
        client_id: 'nobody',
        refresh_token: 'x',
      }).expect(401);
      expect(failureOf(unknown)).toBe('invalid_client');

      const incomplete = await tokenRequest(ctx, {
        grant_type: 'authorization_code',
        client_id: registered.client_id,
      }).expect(400);
      expect(failureOf(incomplete)).toBe('invalid_request');
    });

    it('asks an app with a secret to prove it', async () => {
      const registered = await registerApp(ctx, {
        token_endpoint_auth_method: 'client_secret_basic',
      });
      const pkce = newPkce();
      const fields = async () => ({
        grant_type: 'authorization_code',
        code: await approve(person, registered, pkce),
        redirect_uri: MCP_REDIRECT_URI,
        code_verifier: pkce.verifier,
      });

      await tokenRequest(ctx, {
        ...(await fields()),
        client_id: registered.client_id,
      }).expect(401);
      await tokenRequest(ctx, {
        ...(await fields()),
        client_id: registered.client_id,
        client_secret: 'wrong',
      }).expect(401);
      await tokenRequest(ctx, await fields())
        .set('Authorization', `Basic ${Buffer.from('%:x').toString('base64')}`)
        .expect(401);
      await tokenRequest(ctx, await fields())
        .auth(registered.client_id, registered.client_secret as string)
        .expect(200);
      await tokenRequest(ctx, {
        ...(await fields()),
        client_id: registered.client_id,
        client_secret: registered.client_secret as string,
      }).expect(200);
    });
  });

  describe('refreshing', () => {
    it('replaces both tokens and ends the old access token', async () => {
      const { app, tokens } = await connectApp(ctx, person);
      const res = await refresh(ctx, app, tokens.refresh_token).expect(200);
      const fresh = bodyOf<OAuthTokensOnWire>(res);

      expect(fresh.access_token).not.toBe(tokens.access_token);
      expect(fresh.refresh_token).not.toBe(tokens.refresh_token);
      expect(fresh.scope).toBe(tokens.scope);
      expect(await mcpStatus(fresh.access_token)).toBe(200);
      expect(await mcpStatus(tokens.access_token)).toBe(401);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(1);
    });

    it('honors the token before the current one for a minute only', async () => {
      vi.useFakeTimers({ toFake: ['Date'] });
      vi.setSystemTime(Date.now());
      const { app, tokens } = await connectApp(ctx, person);
      const second = bodyOf<OAuthTokensOnWire>(
        await refresh(ctx, app, tokens.refresh_token).expect(200),
      );

      // The app never saw the answer and tries again.
      const retried = bodyOf<OAuthTokensOnWire>(
        await refresh(ctx, app, tokens.refresh_token).expect(200),
      );
      expect(await mcpStatus(retried.access_token)).toBe(200);
      // The answer it missed is no longer good.
      await refresh(ctx, app, second.refresh_token).expect(400);

      await refresh(ctx, app, retried.refresh_token).expect(200);
    });

    it('ends the connection when an older refresh token comes back later', async () => {
      vi.useFakeTimers({ toFake: ['Date'] });
      vi.setSystemTime(Date.now());
      const { app, tokens } = await connectApp(ctx, person);
      const second = bodyOf<OAuthTokensOnWire>(
        await refresh(ctx, app, tokens.refresh_token).expect(200),
      );

      vi.setSystemTime(Date.now() + 2 * MINUTE_MS);
      const late = await refresh(ctx, app, tokens.refresh_token).expect(400);
      expect(failureOf(late)).toBe('invalid_grant');
      expect(await mcpStatus(second.access_token)).toBe(401);
      await refresh(ctx, app, second.refresh_token).expect(400);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(0);
    });

    it('lets one of two refreshes at once win', async () => {
      const { app, tokens } = await connectApp(ctx, person);
      const results = await Promise.all([
        refresh(ctx, app, tokens.refresh_token),
        refresh(ctx, app, tokens.refresh_token),
      ]);
      const winners = results.filter((res) => res.status === 200);
      expect(winners.length).toBeGreaterThanOrEqual(1);
      const last = bodyOf<OAuthTokensOnWire>(winners[winners.length - 1]);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(1);
      const working = await Promise.all(
        winners.map((res) =>
          mcpStatus(bodyOf<OAuthTokensOnWire>(res).access_token),
        ),
      );
      expect(working).toContain(200);
      expect(last.refresh_token).toBeTruthy();
    });

    it('refuses the refresh token of another app', async () => {
      const { tokens } = await connectApp(ctx, person);
      const other = await registerApp(ctx);
      await refresh(ctx, other, tokens.refresh_token).expect(400);
      expect(await mcpStatus(tokens.access_token)).toBe(200);
    });

    it('ends the access token after an hour and the grant after 90 quiet days', async () => {
      vi.useFakeTimers({ toFake: ['Date'] });
      vi.setSystemTime(Date.now());
      const { app, tokens } = await connectApp(ctx, person);

      vi.setSystemTime(Date.now() + 61 * MINUTE_MS);
      expect(await mcpStatus(tokens.access_token)).toBe(401);
      const fresh = bodyOf<OAuthTokensOnWire>(
        await refresh(ctx, app, tokens.refresh_token).expect(200),
      );

      vi.setSystemTime(Date.now() + 91 * DAY_MS);
      await refresh(ctx, app, fresh.refresh_token).expect(400);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(0);
    });
  });

  describe('keeping app tokens apart from the rest', () => {
    it('does not accept an app token on the rest of the API', async () => {
      const { tokens } = await connectApp(ctx, person);
      for (const token of [tokens.access_token, tokens.refresh_token]) {
        await request(ctx.http)
          .get('/api/notes')
          .set('Authorization', `Bearer ${token}`)
          .expect(401);
        await request(ctx.http)
          .get('/api/auth/me')
          .set('Authorization', `Bearer ${token}`)
          .expect(401);
      }
    });

    it('does not trade an app refresh token for a session', async () => {
      const { tokens } = await connectApp(ctx, person);
      await request(ctx.http)
        .post('/api/auth/refresh')
        .send({ refresh_token: tokens.refresh_token })
        .expect(401);
      await request(ctx.http)
        .post('/api/auth/refresh')
        .send({ refresh_token: tokens.access_token })
        .expect(401);
    });

    it('does not accept a refresh token as an access token', async () => {
      const { tokens } = await connectApp(ctx, person);
      expect(await mcpStatus(tokens.refresh_token)).toBe(401);
    });
  });

  describe('ending access', () => {
    it('lists the connected apps and removes one', async () => {
      const { tokens } = await connectApp(ctx, person);
      await connectApp(ctx, person, { access: 'readOnly' });

      const grants = await grantsOf(person);
      expect(grants).toHaveLength(2);
      expect(grants.map((grant) => grant.access).sort()).toEqual([
        'readOnly',
        'readWrite',
      ]);
      expect(grants[0].appName).toBe('Test App');
      expect(JSON.stringify(grants)).not.toContain('Hash');

      const first = grants.find((grant) => grant.access === 'readWrite')!;
      await person.http.delete(`/api/oauth/grants/${first.id}`).expect(204);
      expect(await mcpStatus(tokens.access_token)).toBe(401);
      expect(await grantsOf(person)).toHaveLength(1);

      const gone = await person.http
        .delete(`/api/oauth/grants/${first.id}`)
        .expect(404);
      expect(bodyOf<{ code: string }>(gone).code).toBe('OAUTH_GRANT_NOT_FOUND');
    });

    it('shows when an app was last used', async () => {
      const { tokens } = await connectApp(ctx, person);
      expect((await grantsOf(person))[0].lastUsedAt).toBeNull();
      await mcpStatus(tokens.access_token);
      expect((await grantsOf(person))[0].lastUsedAt).toBeTruthy();
    });

    it('keeps one person away from another person their apps', async () => {
      const other = await ctx.registerUser('Other');
      const { tokens } = await connectApp(ctx, person);
      const [grant] = await grantsOf(person);

      expect(await grantsOf(other)).toEqual([]);
      await other.http.delete(`/api/oauth/grants/${grant.id}`).expect(404);
      expect(await mcpStatus(tokens.access_token)).toBe(200);
    });

    it('lets the app end its own access', async () => {
      const { app, tokens } = await connectApp(ctx, person);
      await request(ctx.http)
        .post('/api/oauth/revoke')
        .type('form')
        .send({ client_id: app.client_id, token: tokens.refresh_token })
        .expect(200);
      expect(await mcpStatus(tokens.access_token)).toBe(401);
      await refresh(ctx, app, tokens.refresh_token).expect(400);

      // An unknown token is not an error (RFC 7009).
      await request(ctx.http)
        .post('/api/oauth/revoke')
        .type('form')
        .send({ client_id: app.client_id, token: 'unknown' })
        .expect(200);
    });

    it('does not let one app end the access of another', async () => {
      const { tokens } = await connectApp(ctx, person);
      const other = await registerApp(ctx);
      await request(ctx.http)
        .post('/api/oauth/revoke')
        .type('form')
        .send({ client_id: other.client_id, token: tokens.access_token })
        .expect(200);
      expect(await mcpStatus(tokens.access_token)).toBe(200);
    });

    it('ends every app when the password changes', async () => {
      const { app, tokens } = await connectApp(ctx, person);
      await person.http
        .post('/api/auth/change-password')
        .send({ currentPassword: 'password-123', newPassword: 'password-456' })
        .expect(200);
      expect(await mcpStatus(tokens.access_token)).toBe(401);
      await refresh(ctx, app, tokens.refresh_token).expect(400);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(0);
    });

    it('ends with the account', async () => {
      const admin = person;
      const member = await ctx.registerUser('Member');
      const { tokens } = await connectApp(ctx, member);
      await admin.http.delete(`/api/admin/users/${member.id}`).expect(200);
      expect(await mcpStatus(tokens.access_token)).toBe(401);
      expect(await ctx.prisma.oAuthGrant.count()).toBe(0);
    });

    it('stops working while AI apps are turned off, and resumes after', async () => {
      const { tokens } = await connectApp(ctx, person);
      await allowMcp(ctx, false);
      expect(await mcpStatus(tokens.access_token)).toBe(404);
      await allowMcp(ctx, true);
      expect(await mcpStatus(tokens.access_token)).toBe(200);
    });
  });

  describe('the admin switch', () => {
    it('turns AI apps on and off', async () => {
      const admin = person;
      const off = await admin.http
        .patch('/api/admin/settings/mcp')
        .send({ enabled: false })
        .expect(200);
      expect(off.body).toEqual({ enabled: false, isLocked: false });
      await request(ctx.http)
        .get('/.well-known/oauth-authorization-server')
        .expect(404);

      await admin.http
        .patch('/api/admin/settings/mcp')
        .send({ enabled: true })
        .expect(200);
      const on = await admin.http.get('/api/admin/settings/mcp').expect(200);
      expect(on.body).toEqual({ enabled: true, isLocked: false });
    });

    it('is for admins only', async () => {
      const member = await ctx.registerUser('Member');
      await member.http
        .patch('/api/admin/settings/mcp')
        .send({ enabled: false })
        .expect(403);
    });
  });
});
