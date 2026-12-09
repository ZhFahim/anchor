import {
  Body,
  Controller,
  Get,
  HttpCode,
  HttpException,
  HttpStatus,
  Inject,
  Post,
  Query,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import type { Request, Response } from 'express';
import { OAuthTokenService } from './oauth-token.service';
import { OAuthClientService, isValidRedirectUri } from './oauth-client.service';
import { OAuthAuthorizeService } from './oauth-authorize.service';
import { OAuthSessionGuard } from './oauth-session.guard';
import { McpEnabledGuard } from '../../mcp/mcp-enabled.guard';
import { AppConfig } from '../../config/configuration';
import { SlidingWindowRateLimiter } from '../../common/rate-limit/sliding-window.util';

const DCR_WINDOW_MS = 60_000;
const DCR_MAX = 20;

const escapeHtml = (s: string): string =>
  s
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');

const SCOPE_LABELS: Record<string, string> = {
  'read-only': 'Read your notes',
  'read-write': 'Read and edit your notes',
};

/**
 * OAuth 2.1 endpoints (under /api/oauth). Discovery documents live at the
 * issuer root (see OAuthWellKnownController):
 *   - POST /api/oauth/register   (RFC 7591 dynamic client registration)
 *   - GET  /api/oauth/authorize   (consent screen; requires the Anchor session)
 *   - POST /api/oauth/authorize   (consent decision → 302 back to the client)
 *   - POST /api/oauth/token       (authorization_code + refresh_token grants)
 *   - POST /api/oauth/revoke      (RFC 7009)
 */
@Controller('api/oauth')
@UseGuards(McpEnabledGuard)
export class OAuthController {
  private readonly dcrLimiter = new SlidingWindowRateLimiter({
    windowMs: DCR_WINDOW_MS,
    max: DCR_MAX,
  });

  constructor(
    private readonly tokenService: OAuthTokenService,
    private readonly clients: OAuthClientService,
    private readonly authorizeService: OAuthAuthorizeService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  // Dynamic client registration (RFC 7591): no auth required — clients are
  // registered before they have credentials. Throttled per client IP.
  @Post('register')
  async register(@Req() req: Request, @Body() body: Record<string, unknown>) {
    const ip = req.ip ?? req.socket.remoteAddress ?? 'anonymous';
    if (!this.dcrLimiter.tryAcquire(ip)) {
      throw new HttpException(
        {
          error: 'temporarily_unavailable',
          error_description: 'Too many client registrations. Slow down.',
        },
        HttpStatus.TOO_MANY_REQUESTS,
      );
    }

    const redirectUris = Array.isArray(body.redirect_uris)
      ? body.redirect_uris.filter((u): u is string => typeof u === 'string')
      : [];
    if (redirectUris.length === 0) {
      throw new HttpException(
        {
          error: 'invalid_redirect_uri',
          error_description: 'at least one redirect_uri is required',
        },
        HttpStatus.BAD_REQUEST,
      );
    }
    if (redirectUris.some((uri) => !isValidRedirectUri(uri))) {
      throw new HttpException(
        {
          error: 'invalid_redirect_uri',
          error_description:
            'redirect_uri must be an http(s) URL without a fragment',
        },
        HttpStatus.BAD_REQUEST,
      );
    }
    return this.clients.register({
      redirect_uris: redirectUris,
      client_name:
        typeof body.client_name === 'string' ? body.client_name : undefined,
      token_endpoint_auth_method:
        body.token_endpoint_auth_method === 'none'
          ? 'none'
          : 'client_secret_post',
      scope: typeof body.scope === 'string' ? body.scope : undefined,
    });
  }

  @Get('authorize')
  @UseGuards(OAuthSessionGuard)
  async authorize(
    @Req() req: Request,
    @Res() res: Response,
    @Query('client_id') clientId: string,
    @Query('redirect_uri') redirectUri: string,
    @Query('code_challenge') codeChallenge: string,
    @Query('response_type') responseType?: string,
    @Query('code_challenge_method') codeChallengeMethod?: string,
    @Query('scope') scope?: string,
    @Query('state') state?: string,
  ) {
    const user = (req as unknown as { user?: { id: string } }).user;
    if (!user) {
      // A browser navigation without a session should land on the login page.
      const returnTo = encodeURIComponent(
        `${this.appConfig.appUrl}${req.originalUrl}`,
      );
      res.redirect(302, `${this.appConfig.appUrl}/login?returnTo=${returnTo}`);
      return;
    }

    const result = await this.authorizeService.authorize(
      user.id,
      {
        clientId,
        redirectUri,
        codeChallenge,
        responseType,
        codeChallengeMethod,
        scope,
      },
      state,
    );

    if ('error' in result) {
      throw new HttpException(
        { error: result.error, error_description: result.error_description },
        HttpStatus.BAD_REQUEST,
      );
    }

    res.type('html').send(this.consentPage(result));
  }

  @Post('authorize')
  @UseGuards(OAuthSessionGuard)
  async decide(
    @Req() req: Request,
    @Res() res: Response,
    @Body('consent_id') consentId?: string,
    @Body('decision') decision?: string,
  ) {
    const user = (req as unknown as { user?: { id: string } }).user;
    if (!user) {
      throw new HttpException('Unauthorized', HttpStatus.UNAUTHORIZED);
    }
    if (!consentId) {
      throw new HttpException(
        {
          error: 'invalid_request',
          error_description: 'consent_id is required',
        },
        HttpStatus.BAD_REQUEST,
      );
    }
    const result = await this.authorizeService.completeConsent(
      consentId,
      user.id,
      decision === 'approve',
    );

    if ('error' in result) {
      throw new HttpException(
        { error: result.error, error_description: result.error_description },
        HttpStatus.BAD_REQUEST,
      );
    }
    res.redirect(302, result.redirectUri);
  }

  @Post('token')
  @HttpCode(HttpStatus.OK)
  async token(@Body() body: Record<string, unknown>) {
    const grantType = body.grant_type;
    if (grantType !== 'authorization_code' && grantType !== 'refresh_token') {
      throw new HttpException(
        {
          error: 'unsupported_grant_type',
          error_description:
            'grant_type must be authorization_code or refresh_token',
        },
        HttpStatus.BAD_REQUEST,
      );
    }

    const result = await this.tokenService.token({
      grantType,
      code: typeof body.code === 'string' ? body.code : undefined,
      redirectUri:
        typeof body.redirect_uri === 'string' ? body.redirect_uri : undefined,
      refreshToken:
        typeof body.refresh_token === 'string' ? body.refresh_token : undefined,
      clientId: typeof body.client_id === 'string' ? body.client_id : '',
      clientSecret:
        typeof body.client_secret === 'string' ? body.client_secret : undefined,
      codeVerifier:
        typeof body.code_verifier === 'string' ? body.code_verifier : undefined,
      scope: typeof body.scope === 'string' ? body.scope : undefined,
    });

    if ('error' in result) {
      throw new HttpException(result, HttpStatus.BAD_REQUEST);
    }
    return result;
  }

  @Post('revoke')
  @HttpCode(HttpStatus.OK)
  async revoke(@Body() body: Record<string, unknown>) {
    const clientId = typeof body.client_id === 'string' ? body.client_id : '';
    const clientSecret =
      typeof body.client_secret === 'string' ? body.client_secret : undefined;

    // RFC 7009 requires the client to authenticate before revoking.
    if (!clientId) {
      throw new HttpException(
        { error: 'invalid_client', error_description: 'client_id is required' },
        HttpStatus.UNAUTHORIZED,
      );
    }
    const client = await this.clients.validateCredentials(
      clientId,
      clientSecret,
    );
    if (!client) {
      throw new HttpException(
        {
          error: 'invalid_client',
          error_description: 'Client authentication failed',
        },
        HttpStatus.UNAUTHORIZED,
      );
    }

    const token = typeof body.token === 'string' ? body.token : '';
    await this.tokenService.revoke(token, clientId);
    return {};
  }

  private consentPage(result: {
    consentId: string;
    clientName: string;
    scopes: string[];
  }): string {
    const scopes = result.scopes
      .map((s) => `<li>${escapeHtml(SCOPE_LABELS[s] ?? s)}</li>`)
      .join('');
    return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Authorize ${escapeHtml(result.clientName)}</title>
<style>
  body { font-family: system-ui, sans-serif; max-width: 28rem; margin: 4rem auto; padding: 0 1rem; color: #1a1a1a; }
  h1 { font-size: 1.25rem; }
  .scopes { background: #f4f4f5; border-radius: 0.5rem; padding: 0.75rem 1rem; }
  .actions { display: flex; gap: 0.75rem; margin-top: 1.5rem; }
  button { flex: 1; padding: 0.6rem 1rem; border-radius: 0.5rem; border: 1px solid #d4d4d8; cursor: pointer; font-size: 0.95rem; }
  .approve { background: #18181b; color: #fff; border-color: #18181b; }
  .deny { background: #fff; }
</style>
</head>
<body>
  <h1>${escapeHtml(result.clientName)} would like to access your Anchor notes</h1>
  <p>This app is requesting:</p>
  <ul class="scopes">${scopes}</ul>
  <form method="post" action="/api/oauth/authorize" class="actions">
    <input type="hidden" name="consent_id" value="${escapeHtml(result.consentId)}">
    <button type="submit" name="decision" value="approve" class="approve">Approve</button>
    <button type="submit" name="decision" value="deny" class="deny">Deny</button>
  </form>
</body>
</html>`;
  }
}
