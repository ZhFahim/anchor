import { Inject, Injectable } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { AppConfig, McpConfig } from '../../config/configuration';

/**
 * OAuth 2.1 authorization-server discovery metadata (RFC 8414) and
 * protected-resource metadata (RFC 9728 `/oauth-protected-resource`).
 *
 * Anchor is the AS. Its login step is the configured OIDC/IdP when one exists
 * (plain-password installs still work); OAuth scopes reuse the PAT scopes
 * (read-only / read-write). Only endpoints that actually exist are advertised.
 */
@Injectable()
export class OAuthMetadataService {
  constructor(
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
    @Inject(McpConfig.KEY)
    private readonly mcpConfig: ConfigType<typeof McpConfig>,
  ) {}

  /** The issuer external clients address; MCP_PUBLIC_URL overrides APP_URL. */
  private get issuer(): string {
    return this.mcpConfig.publicUrl ?? this.appConfig.appUrl;
  }

  private endpoints() {
    const base = this.issuer;
    return {
      authorizationEndpoint: `${base}/api/oauth/authorize`,
      tokenEndpoint: `${base}/api/oauth/token`,
      jwksUri: `${base}/.well-known/jwks.json`,
      registrationEndpoint: `${base}/api/oauth/register`,
      revocationEndpoint: `${base}/api/oauth/revoke`,
    };
  }

  /** RFC 8414 `/.well-known/oauth-authorization-server` document. */
  serverMetadata() {
    return {
      issuer: this.issuer,
      authorization_endpoint: this.endpoints().authorizationEndpoint,
      token_endpoint: this.endpoints().tokenEndpoint,
      jwks_uri: this.endpoints().jwksUri,
      registration_endpoint: this.endpoints().registrationEndpoint,
      revocation_endpoint: this.endpoints().revocationEndpoint,
      response_types_supported: ['code'],
      grant_types_supported: ['authorization_code', 'refresh_token'],
      token_endpoint_auth_methods_supported: ['client_secret_post', 'none'],
      code_challenge_methods_supported: ['S256'],
      scopes_supported: ['read-only', 'read-write'],
      // OAuth 2.1 (RFC 9700) requires PKCE and short-lived codes.
      require_pkce: true,
    };
  }

  /** RFC 9728 protected-resource metadata. */
  resourceMetadata() {
    return {
      resource: this.issuer,
      authorization_servers: [this.issuer],
      bearer_methods_supported: ['header'],
      scopes_supported: ['read-only', 'read-write'],
    };
  }
}
