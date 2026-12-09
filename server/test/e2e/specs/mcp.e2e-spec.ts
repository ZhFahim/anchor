import { createHash, randomBytes } from 'crypto';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import request from 'supertest';
import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { StreamableHTTPClientTransport } from '@modelcontextprotocol/sdk/client/streamableHttp.js';
import { Actor, bodyOf, createE2EApp, E2EApp } from '../support';
import { PNG_1PX } from '../support/fixtures';

interface DcrResponse {
  client_id: string;
  client_secret?: string;
}

interface TokenResponse {
  access_token: string;
  token_type: string;
  expires_in: number;
  refresh_token: string;
  scope: string;
}

interface DiscoveryResponse {
  issuer: string;
  jwks_uri: string;
}

interface ResourceMetadataResponse {
  bearer_methods_supported: string[];
}

interface JwksResponse {
  keys: { kty: string }[];
}

const mcpUrl = (ctx: E2EApp) =>
  new URL(`http://127.0.0.1:${ctx.address.port}/mcp`);

async function enableMcp(ctx: E2EApp, enabled = true): Promise<void> {
  await ctx.prisma.settings.upsert({
    where: { key: 'mcp_enabled' },
    update: { value: String(enabled) },
    create: { key: 'mcp_enabled', value: String(enabled) },
  });
}

async function connectMcp(ctx: E2EApp, token: string): Promise<Client> {
  const client = new Client({ name: 'e2e', version: '1.0.0' });
  const transport = new StreamableHTTPClientTransport(mcpUrl(ctx), {
    requestInit: { headers: { Authorization: `Bearer ${token}` } },
  });
  await client.connect(transport);
  return client;
}

const pkce = () => {
  const verifier = randomBytes(32).toString('base64url');
  const challenge = createHash('sha256').update(verifier).digest('base64url');
  return { verifier, challenge };
};

/** The consent id the authorize endpoint sent the browser to the page with. */
const parseConsentId = (location: string | undefined): string => {
  const id = decodeURIComponent(
    (location ?? '').match(/[?&]consent_id=([^&]+)/)?.[1] ?? '',
  );
  expect(id).toBeTruthy();
  return id;
};

describe('MCP server', () => {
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
    user = await ctx.registerUser();
  });

  it('returns 404 while the server is disabled', async () => {
    const res = await request(ctx.http)
      .post('/mcp')
      .set('Authorization', `Bearer ${user.token}`)
      .send({ jsonrpc: '2.0', id: 1, method: 'initialize', params: {} });
    expect(res.status).toBe(404);
  });

  it('advertises the OAuth metadata pointer on a 401', async () => {
    await enableMcp(ctx);
    const res = await request(ctx.http)
      .post('/mcp')
      .set('Accept', 'application/json, text/event-stream')
      .send({ jsonrpc: '2.0', id: 1, method: 'initialize', params: {} });
    expect(res.status).toBe(401);
    expect(res.headers['www-authenticate']).toContain(
      'resource_metadata="http://localhost:3000/.well-known/oauth-protected-resource"',
    );
  });

  it('lists tools, searches, reads, and edits notes', async () => {
    await enableMcp(ctx);
    const note = await user.notes.create({
      title: 'Groceries',
      content: '{"ops":[{"insert":"milk\\n"}]}',
    });

    const client = await connectMcp(ctx, user.token);

    const { tools } = await client.listTools();
    const names = tools.map((t) => t.name).sort();
    expect(names).toEqual([
      'list_notes',
      'note_attachments',
      'note_create',
      'note_edit',
      'note_get',
      'note_history',
      'note_reminders',
      'note_render',
      'note_search',
      'tag_manage',
    ]);

    const search = await client.callTool({
      name: 'note_search',
      arguments: { query: 'groc' },
    });
    expect(search.isError).toBeFalsy();
    const notes = (search.structuredContent as { notes: { id: string }[] })
      .notes;
    expect(notes.map((n) => n.id)).toContain(note.id);

    const got = await client.callTool({
      name: 'note_get',
      arguments: { noteId: note.id, mode: 'full' },
    });
    const gotContent = (got.structuredContent as { content: string }).content;
    expect(gotContent).toContain('milk');

    const edit = await client.callTool({
      name: 'note_edit',
      arguments: {
        noteId: note.id,
        edit_op: { op: 'append_line', text: 'eggs' },
      },
    });
    expect(edit.isError).toBeFalsy();
    const updated = await user.notes.read(note.id);
    expect(updated.content).toContain('eggs');
  });

  it('creates notes with checklist lines and attaches files inline', async () => {
    await enableMcp(ctx);
    const tag = await user.tags.create({ name: 'projects' });
    const client = await connectMcp(ctx, user.token);

    const created = await client.callTool({
      name: 'note_create',
      arguments: {
        title: 'Launch plan',
        text: 'Ship the release\n\n- [ ] write notes\n- [x] cut branch',
        tags: ['projects', 'does-not-exist'],
      },
    });
    expect(created.isError).toBeFalsy();
    const createdPayload = created.structuredContent as {
      id: string;
      skippedTags: string[];
    };
    expect(createdPayload.skippedTags).toEqual(['does-not-exist']);

    const stored = await user.notes.read(createdPayload.id);
    expect(stored.title).toBe('Launch plan');
    expect(JSON.parse(stored.content ?? '')).toEqual({
      ops: [
        { insert: 'Ship the release\n' },
        { insert: '\n' },
        { insert: 'write notes\n', attributes: { list: 'unchecked' } },
        { insert: 'cut branch\n', attributes: { list: 'checked' } },
      ],
    });
    expect(stored.tagIds).toEqual([tag.id]);

    const upload = await client.callTool({
      name: 'note_attachments',
      arguments: {
        noteId: createdPayload.id,
        action: 'upload',
        filename: 'pixel.png',
        data: PNG_1PX.toString('base64'),
      },
    });
    expect(upload.isError).toBeFalsy();
    const listed = await user.attachments.list(createdPayload.id);
    expect(listed).toHaveLength(1);
    expect(listed[0].originalFilename).toBe('pixel.png');
  });

  it('enforces the read-only PAT scope on mutating tools', async () => {
    await enableMcp(ctx);
    await user.notes.create({ title: 'protected' });
    const pat = 'e2e-readonly-pat';
    await ctx.prisma.user.update({
      where: { id: user.id },
      data: { apiToken: pat, apiTokenScope: 'readOnly' },
    });

    const client = await connectMcp(ctx, pat);

    // Reads are allowed.
    const search = await client.callTool({
      name: 'note_search',
      arguments: { query: 'protected' },
    });
    expect(search.isError).toBeFalsy();

    // Writes are refused.
    const edit = await client.callTool({
      name: 'note_edit',
      arguments: { noteId: 'whatever', title: 'x' },
    });
    expect(edit.isError).toBe(true);
    const editText = (edit.content as { text: string }[])[0].text;
    expect(editText).toContain('read-only');

    const create = await client.callTool({
      name: 'note_create',
      arguments: { title: 'nope' },
    });
    expect(create.isError).toBe(true);
    expect((create.content as { text: string }[])[0].text).toContain(
      'read-only',
    );
  });

  it('lists note history revisions', async () => {
    await enableMcp(ctx);
    const note = await user.notes.create({ title: 'original' });
    await user.notes.update(note.id, { title: 'renamed' });

    const client = await connectMcp(ctx, user.token);
    const history = await client.callTool({
      name: 'note_history',
      arguments: { noteId: note.id, action: 'list' },
    });
    expect(history.isError).toBeFalsy();
    const revisions = (
      history.structuredContent as {
        revisions: unknown[];
      }
    ).revisions;
    expect(revisions.length).toBeGreaterThanOrEqual(1);
  });
});

describe('OAuth 2.1 authorization server', () => {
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
    user = await ctx.registerUser();
  });

  it('returns 404 on the OAuth endpoints while MCP is disabled', async () => {
    await request(ctx.http)
      .get('/.well-known/oauth-authorization-server')
      .expect(404);
    await request(ctx.http)
      .post('/api/oauth/register')
      .send({ redirect_uris: ['https://app.example/cb'] })
      .expect(404);
  });

  it('serves discovery and JWKS documents at the root', async () => {
    await enableMcp(ctx);
    const meta = await request(ctx.http)
      .get('/.well-known/oauth-authorization-server')
      .expect(200);
    const discovery = bodyOf<DiscoveryResponse>(meta);
    expect(discovery.issuer).toBe('http://localhost:3000');
    expect(discovery.jwks_uri).toContain('/.well-known/jwks.json');

    const resource = await request(ctx.http)
      .get('/.well-known/oauth-protected-resource')
      .expect(200);
    expect(
      bodyOf<ResourceMetadataResponse>(resource).bearer_methods_supported,
    ).toEqual(['header']);

    const jwks = await request(ctx.http)
      .get('/.well-known/jwks.json')
      .expect(200);
    expect(bodyOf<JwksResponse>(jwks).keys[0].kty).toBe('RSA');
  });

  it('completes the full authorization-code + PKCE flow and authorizes MCP', async () => {
    await enableMcp(ctx);
    const { verifier, challenge } = pkce();

    // Dynamic client registration.
    const dcr = await request(ctx.http)
      .post('/api/oauth/register')
      .send({
        redirect_uris: ['https://app.example/cb'],
        client_name: 'E2E app',
        scope: 'read-write',
      })
      .expect(201);
    const { client_id: clientId, client_secret: clientSecret } =
      bodyOf<DcrResponse>(dcr);

    // Authorize: the server records the request and sends the browser to
    // the web app's consent page.
    const authorize = await request(ctx.http)
      .get('/api/oauth/authorize')
      .query({
        client_id: clientId,
        redirect_uri: 'https://app.example/cb',
        code_challenge: challenge,
        scope: 'read-write',
        state: 'st1',
      })
      .set('Authorization', `Bearer ${user.token}`)
      .expect(302);
    expect(authorize.headers.location).toContain('/oauth/consent?consent_id=');
    const consentId = parseConsentId(authorize.headers.location);

    // What the consent page shows: the app's name and the asked-for access.
    const details = await request(ctx.http)
      .get(`/api/oauth/consent/${encodeURIComponent(consentId)}`)
      .set('Authorization', `Bearer ${user.token}`)
      .expect(200);
    expect(details.body).toEqual({
      clientName: 'E2E app',
      scopes: ['read-write'],
    });

    // Without a session it is 401, like every consent call.
    await request(ctx.http)
      .get(`/api/oauth/consent/${encodeURIComponent(consentId)}`)
      .expect(401);

    // Approve → 302 back to the client with the code.
    const decide = await request(ctx.http)
      .post('/api/oauth/authorize')
      .type('form')
      .send({ consent_id: consentId, decision: 'approve' })
      .set('Authorization', `Bearer ${user.token}`)
      .expect(302);
    const location = decide.headers.location;
    const code = location.match(/[?&]code=([^&]+)/)?.[1];
    expect(code).toBeTruthy();
    expect(location).toContain('state=st1');

    // Exchange the code for an access token.
    const tokenRes = await request(ctx.http)
      .post('/api/oauth/token')
      .send({
        grant_type: 'authorization_code',
        code,
        redirect_uri: 'https://app.example/cb',
        client_id: clientId,
        client_secret: clientSecret,
        code_verifier: verifier,
      })
      .expect(200);
    const token = bodyOf<TokenResponse>(tokenRes);
    expect(token.scope).toBe('read-write');

    // The OAuth access token authorizes MCP tool access.
    const client = await connectMcp(ctx, token.access_token);
    const { tools } = await client.listTools();
    expect(tools.length).toBeGreaterThan(0);
  });

  /** Register a client, open and approve a consent; hand back the code. */
  const approvedCode = async () => {
    const dcr = await request(ctx.http)
      .post('/api/oauth/register')
      .send({
        redirect_uris: ['https://app.example/cb'],
        client_name: 'E2E app',
        scope: 'read-write',
      })
      .expect(201);
    const { client_id: clientId, client_secret: clientSecret } =
      bodyOf<DcrResponse>(dcr);
    const { verifier, challenge } = pkce();
    const authorize = await request(ctx.http)
      .get('/api/oauth/authorize')
      .query({
        client_id: clientId,
        redirect_uri: 'https://app.example/cb',
        code_challenge: challenge,
        scope: 'read-write',
      })
      .set('Authorization', `Bearer ${user.token}`)
      .expect(302);
    const consentId = parseConsentId(authorize.headers.location);
    const decide = await request(ctx.http)
      .post('/api/oauth/authorize')
      .type('form')
      .send({ consent_id: consentId, decision: 'approve' })
      .set('Authorization', `Bearer ${user.token}`)
      .expect(302);
    const code = decide.headers.location.match(/[?&]code=([^&]+)/)?.[1];
    if (!code) throw new Error('expected a code in the redirect');
    return { code, clientId, clientSecret, verifier };
  };

  it('keeps authorization codes in the database as hashes, not credentials', async () => {
    await enableMcp(ctx);
    const { code } = await approvedCode();

    const rows = await ctx.prisma.oAuthCode.findMany();
    expect(rows).toHaveLength(1);
    expect(rows[0].codeHash).toBe(
      createHash('sha256').update(code).digest('hex'),
    );
    expect(rows[0].codeHash).not.toBe(code);
  });

  it('lets only one of two concurrent exchanges spend a code', async () => {
    await enableMcp(ctx);
    const { code, clientId, clientSecret, verifier } = await approvedCode();

    const exchange = () =>
      request(ctx.http).post('/api/oauth/token').send({
        grant_type: 'authorization_code',
        code,
        redirect_uri: 'https://app.example/cb',
        client_id: clientId,
        client_secret: clientSecret,
        code_verifier: verifier,
      });
    const [first, second] = await Promise.all([exchange(), exchange()]);

    expect([first.status, second.status].sort()).toEqual([200, 400]);
    // Spending the code removed its row.
    expect(await ctx.prisma.oAuthCode.count()).toBe(0);
  });

  it('sweeps expired codes and consents when the next code is issued', async () => {
    await enableMcp(ctx);
    await ctx.prisma.oAuthCode.create({
      data: {
        codeHash: 'expired-code',
        userId: user.id,
        clientId: 'c',
        redirectUri: 'https://app.example/cb',
        scope: 'read-only',
        expiresAt: new Date(Date.now() - 1_000),
      },
    });
    await ctx.prisma.oAuthConsent.create({
      data: {
        consentHash: 'expired-consent',
        userId: user.id,
        clientId: 'c',
        clientName: 'Old app',
        redirectUri: 'https://app.example/cb',
        codeChallenge: 'x',
        scope: 'read-only',
        expiresAt: new Date(Date.now() - 1_000),
      },
    });

    await approvedCode();

    expect(
      await ctx.prisma.oAuthCode.count({ where: { codeHash: 'expired-code' } }),
    ).toBe(0);
    expect(
      await ctx.prisma.oAuthConsent.count({
        where: { consentHash: 'expired-consent' },
      }),
    ).toBe(0);
  });

  it('refuses to approve the same consent twice', async () => {
    await enableMcp(ctx);
    const dcr = await request(ctx.http)
      .post('/api/oauth/register')
      .send({
        redirect_uris: ['https://app.example/cb'],
        client_name: 'E2E app',
        scope: 'read-write',
      })
      .expect(201);
    const { challenge } = pkce();
    const authorize = await request(ctx.http)
      .get('/api/oauth/authorize')
      .query({
        client_id: bodyOf<DcrResponse>(dcr).client_id,
        redirect_uri: 'https://app.example/cb',
        code_challenge: challenge,
        scope: 'read-write',
      })
      .set('Authorization', `Bearer ${user.token}`)
      .expect(302);
    const consentId = parseConsentId(authorize.headers.location);
    const approve = () =>
      request(ctx.http)
        .post('/api/oauth/authorize')
        .type('form')
        .send({ consent_id: consentId, decision: 'approve' })
        .set('Authorization', `Bearer ${user.token}`);

    await approve().expect(302);
    // A request that arrives late is spent; the browser goes back to the
    // consent page's error state instead of getting raw JSON.
    const again = await approve().expect(303);
    expect(again.headers.location).toContain('/oauth/consent?error=expired');
    // Only the first approval minted a code.
    expect(await ctx.prisma.oAuthCode.count()).toBe(1);
  });

  it('denies consent redirects with access_denied and issues no token', async () => {
    await enableMcp(ctx);
    const { challenge } = pkce();
    const dcr = await request(ctx.http)
      .post('/api/oauth/register')
      .send({ redirect_uris: ['https://app.example/cb'] })
      .expect(201);
    const { client_id: clientId } = bodyOf<DcrResponse>(dcr);

    const authorize = await request(ctx.http)
      .get('/api/oauth/authorize')
      .query({
        client_id: clientId,
        redirect_uri: 'https://app.example/cb',
        code_challenge: challenge,
      })
      .set('Authorization', `Bearer ${user.token}`)
      .expect(302);
    const consentId = parseConsentId(authorize.headers.location);

    const decide = await request(ctx.http)
      .post('/api/oauth/authorize')
      .type('form')
      .send({ consent_id: consentId, decision: 'deny' })
      .set('Authorization', `Bearer ${user.token}`)
      .expect(302);
    expect(decide.headers.location).toContain('error=access_denied');
  });

  it('authorizes via the browser session cookie (no Authorization header)', async () => {
    await enableMcp(ctx);

    // Log in with a password and capture the session cookie.
    const login = await request(ctx.http)
      .post('/api/auth/login')
      .send({ email: user.email, password: 'password-123' })
      .expect(200);
    const setCookie = login.headers['set-cookie'] as unknown as string[];
    const cookie = setCookie
      .map((c) => c.split(';')[0])
      .find((c) => c.startsWith('anchor_session='));
    expect(cookie).toBeTruthy();

    const { challenge } = pkce();
    const dcr = await request(ctx.http)
      .post('/api/oauth/register')
      .send({ redirect_uris: ['https://app.example/cb'] })
      .expect(201);
    const { client_id: clientId } = bodyOf<DcrResponse>(dcr);

    // The consent screen is reachable with only the cookie.
    const authorize = await request(ctx.http)
      .get('/api/oauth/authorize')
      .query({
        client_id: clientId,
        redirect_uri: 'https://app.example/cb',
        code_challenge: challenge,
      })
      .set('Cookie', cookie ?? '')
      .expect(302);
    expect(authorize.headers.location).toContain('/oauth/consent?consent_id=');
  });
});
