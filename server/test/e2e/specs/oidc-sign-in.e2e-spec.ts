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
import * as fs from 'fs';
import { createServer, type RequestListener, type Server } from 'http';
import type { AddressInfo } from 'net';
import request from 'supertest';
import { Configuration, type TokenEndpointResponse } from 'openid-client';
import { OidcClientService } from 'src/auth/oidc/oidc-client.service';
import { OidcStateService } from 'src/auth/oidc/oidc-state.service';
import { PROFILE_IMAGE_MAX_BYTES } from 'src/auth/constants/auth.constants';
import { PROVIDER_PICTURE_TIMEOUT_MS } from 'src/auth/oidc/oidc.constants';
import {
  Actor,
  bodyOf,
  createE2EApp,
  E2EApp,
  enableTotp,
  PNG_1PX,
  type Tokens,
} from '../support';

const ISSUER = 'https://auth.e2e.test';

interface Refusal {
  code: string;
  challenge?: string;
  params?: Record<string, string>;
}

/** How openid-client reports an error answer from the token endpoint. */
const providerRefusal = () => {
  const body = {
    error: 'invalid_client',
    error_description: 'Client authentication failed',
  };
  return Object.assign(new Error('server responded with an error'), {
    ...body,
    cause: body,
  });
};

/**
 * Signing in through the provider on the phone (#118, #250) and the web,
 * with the provider stubbed at its edges: discovery answers with fixed
 * metadata, and the token and userinfo calls answer for one person.
 */
describe('signing in through the provider', () => {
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
        { key: 'oidc_client_id', value: 'anchor' },
        { key: 'oidc_client_secret', value: 'client-secret' },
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
        'anchor',
        'client-secret',
      ),
    );
    vi.spyOn(client, 'exchangeMobileCode').mockResolvedValue({
      access_token: 'idp-access-token',
      claims: () => ({ sub: 'sub-1', email: user.email }),
    } as unknown as TokenEndpointResponse);
    vi.spyOn(client, 'fetchUserInfo').mockResolvedValue({
      sub: 'sub-1',
      email: user.email,
      email_verified: true,
      name: 'Person',
    });
  });

  afterEach(() => {
    vi.restoreAllMocks();
  });

  const phoneSignIn = () =>
    request(ctx.http)
      .post('/api/auth/oidc/exchange/mobile-code')
      .send({ code: 'app-code', code_verifier: 'verifier' });

  it('redeems the code on the server', async () => {
    const session = bodyOf<Tokens>(await phoneSignIn().expect(201));

    await request(ctx.http)
      .get('/api/auth/me')
      .set('Authorization', `Bearer ${session.access_token}`)
      .expect(200);
  });

  it('passes a two-factor step on instead of failing', async () => {
    await enableTotp(ctx, user);

    const body = bodyOf<Refusal>(await phoneSignIn().expect(401));

    expect(body.code).toBe('TWO_FACTOR_REQUIRED');
    expect(body.challenge).toEqual(expect.any(String));
  });

  it("hands on the provider's own error text", async () => {
    vi.spyOn(ctx.get(OidcClientService), 'exchangeMobileCode')
      .mockReset()
      .mockRejectedValue(providerRefusal());

    const refusal = bodyOf<Refusal>(await phoneSignIn().expect(500));

    expect(refusal.code).toBe('OIDC_PROVIDER_ERROR');
    expect(refusal.params).toEqual({ detail: 'Client authentication failed' });
  });

  it("refuses the provider's access token, which older apps send", async () => {
    const res = await request(ctx.http)
      .post('/api/auth/oidc/exchange/mobile')
      .send({ access_token: 'idp-access-token' })
      .expect(426);

    expect(res.body).toMatchObject({
      statusCode: 426,
      code: 'APP_OUTDATED',
      message:
        'This app is too old to sign in with your provider. Update the app to continue.',
    });
    expect(res.body).not.toHaveProperty('access_token');
    const stored = await ctx.prisma.user.findUniqueOrThrow({
      where: { id: user.id },
      select: { oidcSubject: true },
    });
    expect(stored.oidcSubject).toBeNull();
  });

  it("lists the provider's endpoints, so the phone needs no discovery", async () => {
    const res = await request(ctx.http)
      .get('/api/auth/oidc/endpoints')
      .expect(200);

    expect(res.body).toEqual({
      authorizationEndpoint: `${ISSUER}/auth`,
      tokenEndpoint: `${ISSUER}/token`,
      endSessionEndpoint: `${ISSUER}/logout`,
    });
  });

  describe('the profile picture', () => {
    let host: Server;
    let answer: RequestListener;

    beforeAll(async () => {
      host = createServer((req, res) => void answer(req, res));
      await new Promise<void>((resolve) =>
        host.listen(0, '127.0.0.1', resolve),
      );
    });

    afterAll(() => {
      host.closeAllConnections();
      host.close();
    });

    const signInWithPicture = async () => {
      const { port } = host.address() as AddressInfo;
      vi.spyOn(ctx.get(OidcClientService), 'fetchUserInfo').mockResolvedValue({
        sub: 'sub-1',
        email: user.email,
        email_verified: true,
        name: 'Person',
        picture: `http://127.0.0.1:${port}/me`,
      });
      await phoneSignIn().expect(201);
      const stored = await ctx.prisma.user.findUniqueOrThrow({
        where: { id: user.id },
        select: { profileImage: true },
      });
      return stored.profileImage;
    };

    const savedFiles = () =>
      fs
        .readdirSync(ctx.storage.profilesDir)
        .filter((name) => name.startsWith(user.id));

    it('is saved under the type of its content', async () => {
      answer = (_, res) =>
        res.writeHead(200, { 'content-type': 'image/jpeg' }).end(PNG_1PX);

      const picture = await signInWithPicture();

      expect(picture).toMatch(/\.png$/);
      const image = await request(ctx.http)
        .get(picture as string)
        .expect(200);
      expect(image.body).toEqual(PNG_1PX);
    });

    it('is left out when the address answers with something else', async () => {
      answer = (_, res) =>
        res.writeHead(200, { 'content-type': 'image/png' }).end('router page');

      expect(await signInWithPicture()).toBeNull();
      expect(savedFiles()).toEqual([]);
    });

    it('is left out when it is larger than an upload may be', async () => {
      answer = (_, res) =>
        res
          .writeHead(200, { 'content-type': 'image/png' })
          .end(Buffer.concat([PNG_1PX, Buffer.alloc(PROFILE_IMAGE_MAX_BYTES)]));

      expect(await signInWithPicture()).toBeNull();
      expect(savedFiles()).toEqual([]);
    });

    it('does not hold the sign-in up when the answer never ends', async () => {
      const timeout = vi
        .spyOn(AbortSignal, 'timeout')
        .mockImplementation(() => {
          const controller = new AbortController();
          setTimeout(() => controller.abort(), 100);
          return controller.signal;
        });
      answer = (_, res) =>
        void res.writeHead(200, { 'content-type': 'image/png' }).write(PNG_1PX);

      expect(await signInWithPicture()).toBeNull();
      expect(timeout).toHaveBeenCalledWith(PROVIDER_PICTURE_TIMEOUT_MS);
      expect(savedFiles()).toEqual([]);
    });
  });

  describe('on the web', () => {
    const webCallback = async (failure: Error) => {
      vi.spyOn(
        ctx.get(OidcClientService),
        'exchangeCodeForTokens',
      ).mockRejectedValue(failure);
      ctx.get(OidcStateService).storeState('state-1', 'verifier');
      const callback = await request(ctx.http)
        .get('/api/auth/oidc/callback?code=idp-code&state=state-1')
        .expect(302);
      return new URL(callback.headers.location).searchParams;
    };

    it("shows the provider's own error text, like the provider's refusals", async () => {
      const params = await webCallback(providerRefusal());

      expect(params.get('error')).toBe('Client authentication failed');
      expect(params.get('reason')).toBe('OIDC_PROVIDER_ERROR');
      expect(params.has('status')).toBe(false);
    });

    it('keeps the status of a fault of its own, without its text', async () => {
      const params = await webCallback(new Error('secret internal detail'));

      expect(params.get('status')).toBe('500');
      expect(params.get('reason')).toBe('OIDC_SIGN_IN_FAILED');
      expect(params.get('error')).not.toContain('secret internal detail');
    });
  });
});
