import {
  Injectable,
  Logger,
  BadRequestException,
  UnauthorizedException,
  ConflictException,
  ForbiddenException,
  InternalServerErrorException,
  HttpException,
} from '@nestjs/common';
import { randomBytes } from 'crypto';
import type { UserInfoResponse, TokenEndpointResponse } from 'openid-client';
import { SessionService } from '../sessions/session.service';
import { OidcConfigService } from './oidc-config.service';
import {
  OidcClientService,
  type ProviderEndpoints,
} from './oidc-client.service';
import { OidcStateService } from './oidc-state.service';
import { OidcUserService } from './oidc-user.service';
import { TwoFactorService } from '../two-factor/two-factor.service';
import { UserStatus } from '../../generated/prisma/enums';
import type { OidcAuthResult, OidcSignIn, OidcUserClaims } from './oidc.types';
import { getErrorMessage } from './oidc.utils';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';

export type { OidcAuthResult } from './oidc.types';

@Injectable()
export class OidcService {
  private readonly logger = new Logger(OidcService.name);

  constructor(
    private readonly sessions: SessionService,
    private readonly oidcConfigService: OidcConfigService,
    private readonly oidcClientService: OidcClientService,
    private readonly oidcStateService: OidcStateService,
    private readonly oidcUserService: OidcUserService,
    private readonly twoFactor: TwoFactorService,
  ) {}

  /**
   * Get authorization URL to redirect user to OIDC provider
   */
  async getAuthorizationUrl(redirectUrl?: string): Promise<string> {
    const validatedRedirect = this.validateRedirectUrl(redirectUrl);

    // Generate state for CSRF protection
    const state = this.oidcClientService.generateState();

    // Generate PKCE
    const pkce = await this.oidcClientService.generatePKCE();

    // Store state
    this.oidcStateService.storeState(
      state,
      pkce.codeVerifier,
      validatedRedirect,
    );

    // Build authorization URL
    return this.oidcClientService.buildAuthorizationUrl(
      state,
      pkce.codeChallenge,
    );
  }

  /**
   * Handle OIDC callback - exchange code for tokens and create/link user.
   */
  async handleCallback(
    callbackUrl: string,
    stateFromProvider: string,
  ): Promise<OidcSignIn> {
    // Retrieve and validate state
    const storedState = this.oidcStateService.getState(stateFromProvider);
    if (!storedState) {
      throw coded(
        new BadRequestException('Invalid or expired state'),
        ErrorCode.OIDC_STATE_INVALID,
      );
    }

    // Clean up state immediately after validation
    this.oidcStateService.deleteState(stateFromProvider);

    try {
      const tokenResponse = await this.oidcClientService.exchangeCodeForTokens(
        new URL(callbackUrl),
        storedState.state,
        storedState.codeVerifier,
      );
      return {
        userId: await this.userFromTokens(tokenResponse),
        redirectUrl:
          this.validateRedirectUrl(storedState.redirectUrl, '/') ?? '/',
      };
    } catch (error) {
      this.logger.error('OIDC callback error:', error);
      throw this.signInFailure(
        error,
        'Failed to process OIDC callback. Please try again from the login page.',
      );
    }
  }

  /**
   * Create a short-lived one-time code that can be exchanged for the auth result.
   * Used to avoid passing the JWT in the redirect URL.
   */
  createExchangeCode(signIn: OidcSignIn): string {
    const code = randomBytes(32).toString('hex');
    this.oidcStateService.storeExchangeResult(code, signIn);
    return code;
  }

  /**
   * Exchange a one-time code for a session. Code is consumed (single-use),
   * also when the answer is a two-factor step instead.
   */
  async exchangeCode(code: string): Promise<OidcAuthResult> {
    const signIn = this.oidcStateService.consumeExchangeCode(code);
    if (!signIn) {
      throw coded(
        new BadRequestException(
          'Invalid or expired login code. Please sign in again from the login page.',
        ),
        ErrorCode.OIDC_LOGIN_CODE_INVALID,
      );
    }
    return this.completeSignIn(signIn.userId, signIn.redirectUrl);
  }

  /**
   * Throws TWO_FACTOR_REQUIRED or TWO_FACTOR_SETUP_REQUIRED with a challenge,
   * like /login does.
   */
  private async completeSignIn(
    userId: string,
    redirectUrl: string,
  ): Promise<OidcAuthResult> {
    await this.twoFactor.gateSignIn(userId);
    const session = await this.sessions.signIn(userId);
    return { ...session, redirectUrl };
  }

  /**
   * Exchange mobile IdP access token for app tokens. Apps from before the
   * code exchange use it.
   */
  async exchangeMobileToken(accessToken: string): Promise<OidcAuthResult> {
    const userinfo = await this.oidcClientService.fetchUserInfo(accessToken);
    if (!userinfo) {
      throw coded(
        new UnauthorizedException(
          'Invalid or expired OIDC token. Please sign in again.',
        ),
        ErrorCode.OIDC_TOKEN_INVALID,
      );
    }

    const emptyTokenResponse = {
      claims: () => ({}),
    } as unknown as TokenEndpointResponse;
    const claims = this.extractUserClaims(emptyTokenResponse, userinfo);

    const user = await this.oidcUserService.findOrCreateUser(claims);
    this.refusePending(user.status);

    return this.completeSignIn(user.id, '/');
  }

  /**
   * Redeems the phone's authorization code (#118). The phone runs the
   * authorization step and checks the state; the server redeems the code
   * with its own credentials, so providers that require a client secret work
   * and the secret stays on the server. PKCE binds the code to the phone.
   */
  async handleMobileCodeExchange(
    code: string,
    codeVerifier: string,
    nonce?: string,
    iss?: string,
  ): Promise<OidcAuthResult> {
    if (!code || !codeVerifier) {
      throw coded(
        new BadRequestException('Missing authorization code or PKCE verifier.'),
        ErrorCode.OIDC_CALLBACK_INVALID,
      );
    }
    let userId: string;
    try {
      const tokenResponse = await this.oidcClientService.exchangeMobileCode(
        code,
        codeVerifier,
        nonce,
        iss,
      );
      userId = await this.userFromTokens(tokenResponse);
    } catch (error) {
      this.logger.error('OIDC mobile code exchange failed:', error);
      throw this.signInFailure(
        error,
        'Failed to complete the provider sign-in.',
      );
    }
    return this.completeSignIn(userId, '/');
  }

  /** The provider's endpoints, for the phone's authorization step. */
  providerEndpoints(): Promise<ProviderEndpoints> {
    return this.oidcClientService.endpoints();
  }

  /** Signs in or links the person and returns their id. */
  private async userFromTokens(
    tokenResponse: TokenEndpointResponse,
  ): Promise<string> {
    const expectedSubject = (
      tokenResponse as { claims?: () => { sub?: string } | undefined }
    ).claims?.()?.sub;
    // Pass the ID token's subject so userinfo is checked against it.
    const userinfo = tokenResponse.access_token
      ? await this.oidcClientService.fetchUserInfo(
          tokenResponse.access_token,
          expectedSubject,
        )
      : null;

    const claims = this.extractUserClaims(tokenResponse, userinfo);
    // Links to an existing account by email when the email is verified.
    const user = await this.oidcUserService.findOrCreateUser(claims);
    this.refusePending(user.status);
    return user.id;
  }

  private refusePending(status: string): void {
    if (status === UserStatus.pending) {
      throw coded(
        new UnauthorizedException(
          'Account pending approval. Please wait for an administrator to approve your account.',
        ),
        ErrorCode.ACCOUNT_PENDING,
      );
    }
  }

  /**
   * Anchor's own refusals pass through. Anything else is the provider's
   * error, whose text goes along as `detail`, or a fault of Anchor's, which
   * shows only Anchor's own messages.
   */
  private signInFailure(error: unknown, fallback: string): HttpException {
    if (
      error instanceof BadRequestException ||
      error instanceof UnauthorizedException ||
      error instanceof ConflictException ||
      error instanceof ForbiddenException
    ) {
      return error;
    }
    const msg = getErrorMessage(error, fallback);
    const isProviderError =
      !(error instanceof Error) || !!(error as { cause?: unknown }).cause;
    return isProviderError
      ? coded(
          new InternalServerErrorException(`OIDC provider error: ${msg}`),
          ErrorCode.OIDC_PROVIDER_ERROR,
          { detail: msg },
        )
      : coded(
          new InternalServerErrorException(
            error instanceof HttpException ? msg : fallback,
          ),
          ErrorCode.OIDC_SIGN_IN_FAILED,
        );
  }

  /**
   * Extract user claims from OIDC token response and userinfo.
   */
  private extractUserClaims(
    tokenResponse: TokenEndpointResponse,
    userinfo: UserInfoResponse | null,
  ): OidcUserClaims {
    const idTokenClaims =
      (
        tokenResponse as { claims?: () => Record<string, unknown> }
      ).claims?.() ?? {};

    const email = (userinfo?.email ?? idTokenClaims.email) as string;
    const name = (userinfo?.name?.trim() ??
      idTokenClaims.name ??
      userinfo?.preferred_username ??
      email?.split('@')[0]) as string;
    const subject = (userinfo?.sub ?? idTokenClaims.sub) as string;
    const picture = (userinfo?.picture ?? idTokenClaims.picture) as
      string | undefined;
    // Some providers send it as a string.
    const verified = userinfo?.email_verified ?? idTokenClaims.email_verified;
    const emailVerified = verified === true || verified === 'true';

    if (!email || !subject) {
      throw coded(
        new BadRequestException(
          'OIDC provider did not return required claims (email, sub)',
        ),
        ErrorCode.OIDC_CLAIMS_MISSING,
      );
    }

    if (!this.isValidEmail(email)) {
      throw coded(
        new BadRequestException(
          'OIDC provider returned an invalid email claim',
        ),
        ErrorCode.OIDC_EMAIL_INVALID,
      );
    }

    return { email, emailVerified, name, subject, picture };
  }

  /**
   * Resolves a redirect against the app URL and returns its path, search and
   * hash; anything that leaves the app's origin is rejected. Returns undefined
   * for empty. Throws if invalid, unless a fallback is given.
   */
  private validateRedirectUrl(
    redirectUrl: string | undefined,
    fallback?: string,
  ): string | undefined {
    const trimmed = redirectUrl?.trim();
    if (!trimmed) {
      return fallback;
    }
    try {
      const app = new URL(this.oidcConfigService.getAppUrl());
      const redirect = new URL(trimmed, app);
      if (redirect.origin === app.origin) {
        return redirect.pathname + redirect.search + redirect.hash;
      }
    } catch {
      // Not a URL.
    }
    this.logger.warn(`Invalid redirect URL: ${trimmed}`);
    if (fallback !== undefined) return fallback;
    throw coded(
      new BadRequestException('Invalid redirect URL'),
      ErrorCode.OIDC_REDIRECT_INVALID,
    );
  }

  private isValidEmail(value: string): boolean {
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    return (
      typeof value === 'string' && value.length <= 255 && emailRegex.test(value)
    );
  }
}
