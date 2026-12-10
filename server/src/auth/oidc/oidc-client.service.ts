import {
  BadRequestException,
  Injectable,
  Logger,
  InternalServerErrorException,
} from '@nestjs/common';
import {
  createRemoteJWKSet,
  decodeProtectedHeader,
  jwtVerify,
  type JWTPayload,
} from 'jose';
import {
  discovery,
  buildAuthorizationUrl,
  buildEndSessionUrl,
  authorizationCodeGrant,
  fetchUserInfo,
  randomState,
  randomPKCECodeVerifier,
  calculatePKCECodeChallenge,
  skipSubjectCheck,
  skipStateCheck,
  type AuthorizationCodeGrantChecks,
  allowInsecureRequests,
  type Configuration,
  type UserInfoResponse,
  type TokenEndpointResponse,
  ClientSecretPost,
} from 'openid-client';
import { OidcConfigService } from './oidc-config.service';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import {
  BACKCHANNEL_LOGOUT_EVENT,
  LOGOUT_TOKEN_CLOCK_TOLERANCE_SECONDS,
  LOGOUT_TOKEN_MAX_AGE,
  SIGNED_OUT_STATE,
} from './oidc.constants';

/** The mobile app's OAuth redirect URI (see the README's mobile setup). */
const MOBILE_REDIRECT_URI = 'anchor://oidc/callback';

/**
 * Client auth for public clients (no secret).
 * Sends client_id and client_secret (empty) - some IdPs require
 * client_secret to be present in the token request even for public clients.
 */
const PublicClientAuth = (
  _as: unknown,
  client: { client_id: string },
  body: URLSearchParams,
) => {
  body.set('client_id', client.client_id);
  body.set('client_secret', '');
};

/** The provider's endpoints, so the phone needs no discovery of its own. */
export interface ProviderEndpoints {
  authorizationEndpoint: string;
  tokenEndpoint: string;
  endSessionEndpoint?: string;
}

export interface LogoutClaims {
  sub?: string;
  sid?: string;
}

const invalidLogoutToken = (reason: string) =>
  coded(
    new BadRequestException(`Invalid logout token: ${reason}`),
    ErrorCode.OIDC_LOGOUT_TOKEN_INVALID,
  );

@Injectable()
export class OidcClientService {
  private readonly logger = new Logger(OidcClientService.name);
  // jose caches the provider's keys per set.
  private readonly keySets = new Map<
    string,
    ReturnType<typeof createRemoteJWKSet>
  >();

  constructor(private readonly oidcConfigService: OidcConfigService) {}

  /**
   * Get OIDC client configuration via OpenID discovery.
   */
  async getConfiguration(): Promise<Configuration> {
    const oidcConfig = await this.oidcConfigService.getConfig();
    if (!oidcConfig.enabled || !oidcConfig.issuerUrl || !oidcConfig.clientId) {
      throw coded(
        new InternalServerErrorException('OIDC is not properly configured'),
        ErrorCode.OIDC_MISCONFIGURED,
      );
    }

    try {
      const issuerUrl = new URL(oidcConfig.issuerUrl);

      const clientAuth = oidcConfig.clientSecret
        ? ClientSecretPost(oidcConfig.clientSecret)
        : PublicClientAuth;

      // Self-hosted providers often use plain http on a LAN, which
      // openid-client refuses unless allowed.
      const insecureIssuer = issuerUrl.protocol === 'http:';

      const config = await discovery(
        issuerUrl,
        oidcConfig.clientId,
        {
          redirect_uris: [this.getCallbackUrl()],
          response_types: ['code'],
        },
        clientAuth,
        insecureIssuer ? { execute: [allowInsecureRequests] } : undefined,
      );

      return config;
    } catch (error) {
      this.logger.error('Failed to initialize OIDC configuration:', error);
      throw coded(
        new InternalServerErrorException(
          'Failed to initialize OIDC configuration. Check your OIDC settings.',
        ),
        ErrorCode.OIDC_MISCONFIGURED,
      );
    }
  }

  /**
   * Build authorization URL
   */
  async buildAuthorizationUrl(
    state: string,
    codeChallenge?: string,
  ): Promise<string> {
    const config = await this.getConfiguration();

    const params: Record<string, string> = {
      redirect_uri: this.getCallbackUrl(),
      response_type: 'code',
      scope: 'openid email profile',
      state,
    };

    if (codeChallenge) {
      params.code_challenge = codeChallenge;
      params.code_challenge_method = 'S256';
    }

    const authUrl = buildAuthorizationUrl(config, params);
    return authUrl.toString();
  }

  /**
   * Exchange authorization code for tokens
   */
  async exchangeCodeForTokens(
    callbackUrl: URL,
    expectedState: string,
    codeVerifier?: string,
  ): Promise<TokenEndpointResponse> {
    const config = await this.getConfiguration();

    const checks: { expectedState: string; pkceCodeVerifier?: string } = {
      expectedState,
    };
    if (codeVerifier) {
      checks.pkceCodeVerifier = codeVerifier;
    }

    return authorizationCodeGrant(config, callbackUrl, checks);
  }

  /**
   * Exchange an authorization code delivered to the mobile app's redirect URI
   * (`anchor://oidc/callback`). The mobile app ran the authorize + PKCE step
   * itself as a public client; the exchange happens here so confidential
   * clients (mandatory client secret) work too. The state was validated by the
   * app when the provider redirected, so only PKCE is checked again. The
   * nonce comes from AppAuth (it generates one automatically and the provider
   * echoes it into the id token), and `iss` carries the RFC 9207 issuer
   * parameter when the provider sends one.
   */
  async exchangeMobileCode(
    code: string,
    codeVerifier: string,
    nonce?: string,
    iss?: string,
  ): Promise<TokenEndpointResponse> {
    const config = await this.getConfiguration();
    const params = new URLSearchParams({ code });
    if (iss) params.set('iss', iss);
    const callbackUrl = new URL(`${MOBILE_REDIRECT_URI}?${params.toString()}`);
    // AppAuth generates a nonce automatically and real providers echo it
    // into the id token; without expectedNonce, openid-client treats the
    // id token's nonce claim as unexpected and rejects the exchange. An
    // app that saw no nonce gets the fail-closed "no nonce expected" check.
    const checks: AuthorizationCodeGrantChecks = {
      expectedState: skipStateCheck,
      pkceCodeVerifier: codeVerifier,
    };
    if (nonce) checks.expectedNonce = nonce;
    return authorizationCodeGrant(config, callbackUrl, checks);
  }

  async endpoints(): Promise<ProviderEndpoints> {
    const metadata = (await this.getConfiguration()).serverMetadata();
    if (!metadata.authorization_endpoint || !metadata.token_endpoint) {
      throw coded(
        new InternalServerErrorException(
          'The OIDC provider does not list its authorization and token endpoints.',
        ),
        ErrorCode.OIDC_MISCONFIGURED,
      );
    }
    return {
      authorizationEndpoint: metadata.authorization_endpoint,
      tokenEndpoint: metadata.token_endpoint,
      ...(metadata.end_session_endpoint
        ? { endSessionEndpoint: metadata.end_session_endpoint }
        : {}),
    };
  }

  /**
   * Where the browser goes to sign out of the provider too, then back to the
   * callback URL. Undefined when the provider has no end_session_endpoint.
   */
  async signOutUrl(idToken: string): Promise<string | undefined> {
    const config = await this.getConfiguration();
    if (!config.serverMetadata().end_session_endpoint) return undefined;
    return buildEndSessionUrl(config, {
      id_token_hint: idToken,
      post_logout_redirect_uri: this.getCallbackUrl(),
      state: SIGNED_OUT_STATE,
    }).toString();
  }

  /**
   * Checks a back-channel logout token as OpenID Connect Back-Channel Logout
   * 1.0 asks, and returns who it signs out.
   */
  async verifyLogoutToken(logoutToken: string): Promise<LogoutClaims> {
    const config = await this.getConfiguration();
    const metadata = config.serverMetadata();
    const { clientId, clientSecret } = await this.oidcConfigService.getConfig();

    let alg: string | undefined;
    try {
      ({ alg } = decodeProtectedHeader(logoutToken));
    } catch {
      throw invalidLogoutToken('not a JWT');
    }
    // A provider without a signing key signs with the client secret.
    const isSecretSigned = alg?.startsWith('HS') ?? false;
    if (isSecretSigned && !clientSecret) {
      throw invalidLogoutToken(
        'signed with a client secret Anchor does not have',
      );
    }
    if (!isSecretSigned && !metadata.jwks_uri) {
      throw invalidLogoutToken('the provider lists no signing keys');
    }

    let payload: JWTPayload;
    try {
      const options = {
        issuer: metadata.issuer,
        audience: clientId,
        maxTokenAge: LOGOUT_TOKEN_MAX_AGE,
        clockTolerance: LOGOUT_TOKEN_CLOCK_TOLERANCE_SECONDS,
        requiredClaims: ['iat', 'jti'],
      };
      ({ payload } = isSecretSigned
        ? await jwtVerify(logoutToken, new TextEncoder().encode(clientSecret), {
            ...options,
            algorithms: ['HS256', 'HS384', 'HS512'],
          })
        : await jwtVerify(
            logoutToken,
            this.keySet(metadata.jwks_uri as string),
            options,
          ));
    } catch (error) {
      throw invalidLogoutToken(
        error instanceof Error ? error.message : 'signature check failed',
      );
    }

    const events = payload.events as Record<string, unknown> | undefined;
    if (
      typeof events?.[BACKCHANNEL_LOGOUT_EVENT] !== 'object' ||
      events[BACKCHANNEL_LOGOUT_EVENT] === null
    ) {
      throw invalidLogoutToken('no back-channel logout event');
    }
    if (payload.nonce !== undefined) {
      throw invalidLogoutToken('it carries a nonce');
    }
    const sub = typeof payload.sub === 'string' ? payload.sub : undefined;
    const sid = typeof payload.sid === 'string' ? payload.sid : undefined;
    if (!sub && !sid) {
      throw invalidLogoutToken('it names neither a person nor a session');
    }
    return { ...(sub ? { sub } : {}), ...(sid ? { sid } : {}) };
  }

  private keySet(jwksUri: string) {
    let keySet = this.keySets.get(jwksUri);
    if (!keySet) {
      keySet = createRemoteJWKSet(new URL(jwksUri));
      this.keySets.set(jwksUri, keySet);
    }
    return keySet;
  }

  /**
   * Fetch user info from OIDC provider.
   * When expectedSubject is provided (e.g. from ID token), validates that userinfo sub matches per OpenID spec.
   */
  async fetchUserInfo(
    accessToken: string,
    expectedSubject?: string,
  ): Promise<UserInfoResponse | null> {
    try {
      const config = await this.getConfiguration();
      return await fetchUserInfo(
        config,
        accessToken,
        expectedSubject ?? skipSubjectCheck,
      );
    } catch (error) {
      this.logger.warn('Failed to fetch userinfo:', error);
      return null;
    }
  }

  /**
   * Generate PKCE code verifier and challenge
   */
  async generatePKCE(): Promise<{
    codeVerifier: string;
    codeChallenge: string;
  }> {
    const codeVerifier = randomPKCECodeVerifier();
    const codeChallenge = await calculatePKCECodeChallenge(codeVerifier);
    return { codeVerifier, codeChallenge };
  }

  /**
   * Generate random state for CSRF protection
   */
  generateState(): string {
    return randomState();
  }

  /**
   * Get callback URL
   */
  private getCallbackUrl(): string {
    return this.oidcConfigService.getOidcCallbackUrl();
  }
}
