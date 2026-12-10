import {
  Controller,
  Get,
  Post,
  Body,
  Query,
  Req,
  Res,
  Header,
  HttpCode,
  BadRequestException,
  HttpException,
  InternalServerErrorException,
} from '@nestjs/common';
import type { Request, Response } from 'express';
import { OidcService } from './oidc.service';
import { OidcConfigService } from './oidc-config.service';
import { SessionCookieService } from '../session-cookie.service';
import { getErrorMessage } from './oidc.utils';
import { SIGNED_OUT_STATE } from './oidc.constants';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';

@Controller('api/auth/oidc')
export class OidcController {
  constructor(
    private readonly oidcService: OidcService,
    private readonly oidcConfigService: OidcConfigService,
    private readonly sessionCookie: SessionCookieService,
  ) {}

  /**
   * Get OIDC configuration (public endpoint)
   */
  @Get('config')
  async getConfig() {
    return this.oidcConfigService.getPublicConfig();
  }

  /**
   * Initiate OIDC login flow
   */
  @Get('initiate')
  async initiate(
    @Query('redirect') redirectUrl: string | undefined,
    @Res() res: Response,
  ) {
    try {
      const isEnabled = await this.oidcConfigService.isEnabled();
      if (!isEnabled) {
        throw coded(
          new BadRequestException('OIDC is not enabled'),
          ErrorCode.OIDC_DISABLED,
        );
      }

      const authUrl = await this.oidcService.getAuthorizationUrl(redirectUrl);
      return res.redirect(authUrl);
    } catch (error) {
      if (error instanceof BadRequestException) {
        throw error;
      }
      throw coded(
        new InternalServerErrorException('Failed to initiate OIDC login'),
        ErrorCode.OIDC_SIGN_IN_FAILED,
      );
    }
  }

  /**
   * Handle OIDC callback - redirects to frontend with one-time exchange code
   */
  @Get('callback')
  async callback(
    @Req() req: Request,
    @Query('code') code: string | undefined,
    @Query('state') state: string | undefined,
    @Query('error') error: string | undefined,
    @Query('error_description') errorDescription: string | undefined,
    @Res() res: Response,
  ) {
    const frontendUrl = this.oidcConfigService.getAppUrl();

    // The provider sends people back here after signing them out.
    if (!code && !error && (!state || state === SIGNED_OUT_STATE)) {
      return res.redirect(`${frontendUrl}/login`);
    }

    if (error) {
      const errorMsg = errorDescription || error;
      return res.redirect(
        `${frontendUrl}/login?error=${encodeURIComponent(errorMsg)}&reason=${ErrorCode.OIDC_PROVIDER_ERROR}`,
      );
    }

    // Anchor's own errors carry a status; the provider's come without one.
    if (!code || !state) {
      return res.redirect(
        `${frontendUrl}/login?error=${encodeURIComponent('Missing authorization code or state')}&status=400&reason=${ErrorCode.OIDC_CALLBACK_INVALID}`,
      );
    }

    try {
      const callbackUrl = `${this.oidcConfigService.getAppUrl()}${req.originalUrl}`;
      const result = await this.oidcService.handleCallback(callbackUrl, state);
      const exchangeCode = this.oidcService.createExchangeCode(result);
      const redirectUrl = result.redirectUrl ?? '/';

      return res.redirect(
        `${frontendUrl}/login?code=${encodeURIComponent(exchangeCode)}&redirect=${encodeURIComponent(redirectUrl)}`,
      );
    } catch (error) {
      const detail = providerDetailOf(error);
      if (detail) {
        return res.redirect(
          `${frontendUrl}/login?error=${encodeURIComponent(detail)}&reason=${ErrorCode.OIDC_PROVIDER_ERROR}`,
        );
      }
      const errorMsg = getErrorMessage(
        error,
        'Failed to process OIDC callback',
      );
      const status = error instanceof HttpException ? error.getStatus() : 500;
      const reason = codeOf(error) ?? ErrorCode.OIDC_SIGN_IN_FAILED;
      return res.redirect(
        `${frontendUrl}/login?error=${encodeURIComponent(errorMsg)}&status=${status}&reason=${reason}`,
      );
    }
  }

  /**
   * Exchange a one-time code for access token and user
   */
  @Post('exchange')
  async exchange(
    @Body('code') code: string | undefined,
    @Res({ passthrough: true }) res: Response,
  ) {
    if (!code || typeof code !== 'string') {
      throw coded(
        new BadRequestException('Missing or invalid code'),
        ErrorCode.OIDC_LOGIN_CODE_INVALID,
      );
    }
    const result = await this.oidcService.exchangeCode(code);
    this.sessionCookie.set(res, result.user.id);
    return result;
  }

  /**
   * Exchange mobile IdP access token for app tokens
   */
  @Post('exchange/mobile')
  async exchangeMobile(@Body('access_token') accessToken: string | undefined) {
    if (!accessToken || typeof accessToken !== 'string') {
      throw coded(
        new BadRequestException('Missing or invalid access_token'),
        ErrorCode.OIDC_TOKEN_INVALID,
      );
    }
    return this.oidcService.exchangeMobileToken(accessToken);
  }

  /**
   * Redeems the phone's authorization code and PKCE verifier with the
   * server's client secret (#118), so providers that require a secret work
   * and the secret stays on the server.
   */
  @Post('exchange/mobile-code')
  async exchangeMobileCode(
    @Body('code') code: unknown,
    @Body('code_verifier') codeVerifier: unknown,
    @Body('nonce') nonce: unknown,
    @Body('iss') iss: unknown,
  ) {
    const isNonEmptyString = (value: unknown): value is string =>
      typeof value === 'string' && value.trim().length > 0;
    const isOptionalString = (value: unknown): value is string | undefined =>
      value === undefined || isNonEmptyString(value);

    if (!isNonEmptyString(code) || !isNonEmptyString(codeVerifier)) {
      throw coded(
        new BadRequestException('Missing authorization code or PKCE verifier'),
        ErrorCode.OIDC_CALLBACK_INVALID,
      );
    }
    if (!isOptionalString(nonce) || !isOptionalString(iss)) {
      throw coded(
        new BadRequestException('Invalid nonce or issuer parameter'),
        ErrorCode.OIDC_CALLBACK_INVALID,
      );
    }
    return this.oidcService.handleMobileCodeExchange(
      code,
      codeVerifier,
      nonce,
      iss,
    );
  }

  /** The provider's endpoints, so the phone can skip discovery. */
  @Get('endpoints')
  async endpoints() {
    return this.oidcService.providerEndpoints();
  }

  /**
   * OpenID Connect Back-Channel Logout: the provider calls this when someone
   * signs out there, and their Anchor sessions from that sign-in end too.
   */
  @Post('backchannel-logout')
  @HttpCode(200)
  @Header('Cache-Control', 'no-store')
  async backChannelLogout(@Body('logout_token') logoutToken: unknown) {
    if (typeof logoutToken !== 'string' || !logoutToken.trim()) {
      throw coded(
        new BadRequestException('Missing logout_token'),
        ErrorCode.OIDC_LOGOUT_TOKEN_INVALID,
      );
    }
    await this.oidcService.handleBackChannelLogout(logoutToken);
  }
}

/** The provider's own error text, when the provider refused the sign-in. */
function providerDetailOf(error: unknown): string | undefined {
  if (codeOf(error) !== ErrorCode.OIDC_PROVIDER_ERROR) return undefined;
  const { params } = (error as HttpException).getResponse() as {
    params?: { detail?: unknown };
  };
  return typeof params?.detail === 'string' ? params.detail : undefined;
}

function codeOf(error: unknown): string | undefined {
  if (!(error instanceof HttpException)) return undefined;
  const body = error.getResponse();
  if (typeof body !== 'object' || body === null) return undefined;
  const { code } = body as { code?: unknown };
  return typeof code === 'string' ? code : undefined;
}
