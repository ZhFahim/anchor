import {
  Injectable,
  Logger,
  BadRequestException,
  UnauthorizedException,
  ConflictException,
  ForbiddenException,
  InternalServerErrorException,
} from '@nestjs/common';
import { randomBytes } from 'crypto';
import type { UserInfoResponse, TokenEndpointResponse } from 'openid-client';
import { SessionService } from '../sessions/session.service';
import { OidcConfigService } from './oidc-config.service';
import { OidcClientService } from './oidc-client.service';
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
      // Parse callback URL
      const callbackUrlObj = new URL(callbackUrl);

      // Exchange code for tokens
      const tokenResponse = await this.oidcClientService.exchangeCodeForTokens(
        callbackUrlObj,
        storedState.state,
        storedState.codeVerifier,
      );

      // Fetch user info (pass subject from ID token when available for OpenID spec validation)
      const expectedSubject = (
        tokenResponse as { claims?: () => { sub?: string } }
      ).claims?.()?.sub;
      const userinfo = tokenResponse.access_token
        ? await this.oidcClientService.fetchUserInfo(
            tokenResponse.access_token,
            expectedSubject,
          )
        : null;

      // Extract user claims from token response and userinfo
      const claims = this.extractUserClaims(tokenResponse, userinfo);

      // Find or create user (auto-links by email when match found)
      const user = await this.oidcUserService.findOrCreateUser(claims);

      // Check if user is pending approval
      if (user.status === UserStatus.pending) {
        throw coded(
          new UnauthorizedException(
            'Account pending approval. Please wait for an administrator to approve your account.',
          ),
          ErrorCode.ACCOUNT_PENDING,
        );
      }

      return {
        userId: user.id,
        redirectUrl:
          this.validateRedirectUrl(storedState.redirectUrl, '/') ?? '/',
      };
    } catch (error) {
      this.logger.error('OIDC callback error:', error);
      if (
        error instanceof BadRequestException ||
        error instanceof UnauthorizedException ||
        error instanceof ConflictException ||
        error instanceof ForbiddenException
      ) {
        throw error;
      }
      const msg = getErrorMessage(
        error,
        'Failed to process OIDC callback. Please try again from the login page.',
      );
      const isProviderError =
        !(error instanceof Error) || (error as { cause?: unknown }).cause;
      throw coded(
        new InternalServerErrorException(
          isProviderError ? `OIDC provider error: ${msg}` : msg,
        ),
        isProviderError
          ? ErrorCode.OIDC_PROVIDER_ERROR
          : ErrorCode.OIDC_SIGN_IN_FAILED,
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
   * Exchange mobile IdP access token for app tokens.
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

    if (user.status === UserStatus.pending) {
      throw coded(
        new UnauthorizedException(
          'Account pending approval. Please wait for an administrator to approve your account.',
        ),
        ErrorCode.ACCOUNT_PENDING,
      );
    }

    return this.completeSignIn(user.id, '/');
  }

  /**
   * Exchange a mobile app's authorization code for app tokens (#118).
   *
   * The mobile app runs the authorization-code + PKCE flow directly with the
   * provider (a public client) but sends the code + its PKCE verifier here so
   * the token exchange happens server-side with the configured client secret.
   * This supports providers that only accept confidential clients (a client
   * secret is mandatory) while keeping that secret off the device. The app
   * validated the state when the provider redirected, so the exchange skips
   * the server's state check and relies on PKCE for code-interception
   * protection.
   */
  async handleMobileCodeExchange(
    code: string,
    codeVerifier: string,
    nonce?: string,
    iss?: string,
  ): Promise<OidcAuthResult & { id_token?: string }> {
    if (!code || !codeVerifier) {
      throw coded(
        new BadRequestException('Missing authorization code or PKCE verifier.'),
        ErrorCode.OIDC_CALLBACK_INVALID,
      );
    }

    try {
      const tokenResponse = await this.oidcClientService.exchangeMobileCode(
        code,
        codeVerifier,
        nonce,
        iss,
      );

      const expectedSubject = (
        tokenResponse as { claims?: () => { sub?: string } }
      ).claims?.()?.sub;
      const userinfo = tokenResponse.access_token
        ? await this.oidcClientService.fetchUserInfo(
            tokenResponse.access_token,
            expectedSubject,
          )
        : null;

      const claims = this.extractUserClaims(tokenResponse, userinfo);
      const user = await this.oidcUserService.findOrCreateUser(claims);

      if (user.status === UserStatus.pending) {
        throw coded(
          new UnauthorizedException(
            'Account pending approval. Please wait for an administrator to approve your account.',
          ),
          ErrorCode.ACCOUNT_PENDING,
        );
      }

      // The IdP id token rides along so the app can end the provider session
      // on logout (#238).
      const idToken = (tokenResponse as { id_token?: string }).id_token;
      const result = await this.completeSignIn(user.id, '/');
      return { ...result, ...(idToken ? { id_token: idToken } : {}) };
    } catch (error) {
      if (
        error instanceof BadRequestException ||
        error instanceof UnauthorizedException
      ) {
        throw error;
      }
      this.logger.error('OIDC mobile code exchange failed:', error);
      const msg = getErrorMessage(
        error,
        'Failed to complete the provider sign-in.',
      );
      const isProviderError =
        !(error instanceof Error) || (error as { cause?: unknown }).cause;
      throw coded(
        new UnauthorizedException(
          isProviderError ? `OIDC provider error: ${msg}` : msg,
        ),
        isProviderError
          ? ErrorCode.OIDC_PROVIDER_ERROR
          : ErrorCode.OIDC_SIGN_IN_FAILED,
      );
    }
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
