import {
  BadRequestException,
  Body,
  Controller,
  Get,
  HttpCode,
  HttpException,
  HttpStatus,
  Inject,
  Param,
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
import { OAuthCodeStore } from './oauth-code.store';
import { OAuthSessionGuard } from './oauth-session.guard';
import { McpEnabledGuard } from '../../mcp/mcp-enabled.guard';
import { AppConfig } from '../../config/configuration';
import { SlidingWindowRateLimiter } from '../../common/rate-limit/sliding-window.util';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';

const DCR_WINDOW_MS = 60_000;
const DCR_MAX = 20;

/**
 * OAuth 2.1 endpoints (under /api/oauth). Discovery documents live at the
 * issuer root (see OAuthWellKnownController):
 *   - POST /api/oauth/register   (RFC 7591 dynamic client registration)
 *   - GET  /api/oauth/authorize   (records the request; sends the browser to
 *                                  the web app's consent page)
 *   - GET  /api/oauth/consent/:id (what the consent page shows; needs the session)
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
    private readonly codes: OAuthCodeStore,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  /** The web app's consent page, on the same origin as the API in a normal deployment. */
  private get consentPageUrl(): string {
    return `${this.appConfig.appUrl.replace(/\/+$/, '')}/oauth/consent`;
  }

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

    const consentId = encodeURIComponent(result.consentId);
    res.redirect(302, `${this.consentPageUrl}?consent_id=${consentId}`);
  }

  /** What the consent page shows for a pending request: the app and the access it asked for. */
  @Get('consent/:consentId')
  @UseGuards(McpEnabledGuard, OAuthSessionGuard)
  async consent(@Req() req: Request, @Param('consentId') consentId: string) {
    const user = (req as unknown as { user?: { id: string } }).user;
    if (!user) {
      // The page is only ever reached with a session; without one there is
      // nothing to show.
      throw new HttpException('Unauthorized', HttpStatus.UNAUTHORIZED);
    }
    const consent = await this.codes.peekConsent(consentId);
    if (!consent) {
      throw coded(
        new BadRequestException(
          'Consent expired or already used. Please start the flow again.',
        ),
        ErrorCode.OAUTH_CONSENT_INVALID,
      );
    }
    return { clientName: consent.clientName, scopes: consent.scope.split(' ') };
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
      // This is the consent page's own form. The request is spent, so send
      // the browser back to the page, which explains it in the app's words.
      res.redirect(303, `${this.consentPageUrl}?error=expired`);
      return;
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
}
