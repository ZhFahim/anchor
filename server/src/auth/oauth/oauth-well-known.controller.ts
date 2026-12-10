import { Controller, Get, Inject, UseGuards } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { AppConfig } from '../../config/configuration';
import { McpEnabledGuard } from '../../mcp/mcp-enabled.guard';
import { MCP_PATH } from '../../mcp/mcp.constants';
import { OAUTH_SCOPES } from './oauth.constants';

/**
 * Where AI apps look up how to sign in. These sit at the site root because
 * that is where the standards put them; the web app passes them through.
 */
@Controller('.well-known')
@UseGuards(McpEnabledGuard)
export class OAuthWellKnownController {
  constructor(
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  /** RFC 8414 */
  @Get('oauth-authorization-server')
  authorizationServer() {
    const { appUrl } = this.appConfig;
    return {
      issuer: appUrl,
      authorization_endpoint: `${appUrl}/oauth/authorize`,
      token_endpoint: `${appUrl}/api/oauth/token`,
      registration_endpoint: `${appUrl}/api/oauth/register`,
      revocation_endpoint: `${appUrl}/api/oauth/revoke`,
      response_types_supported: ['code'],
      grant_types_supported: ['authorization_code', 'refresh_token'],
      code_challenge_methods_supported: ['S256'],
      token_endpoint_auth_methods_supported: [
        'none',
        'client_secret_basic',
        'client_secret_post',
      ],
      revocation_endpoint_auth_methods_supported: [
        'none',
        'client_secret_basic',
        'client_secret_post',
      ],
      scopes_supported: OAUTH_SCOPES,
      authorization_response_iss_parameter_supported: true,
    };
  }

  /** RFC 9728. Apps ask for it with or without the resource's path. */
  @Get(['oauth-protected-resource', `oauth-protected-resource${MCP_PATH}`])
  protectedResource() {
    const { appUrl } = this.appConfig;
    return {
      resource: `${appUrl}${MCP_PATH}`,
      authorization_servers: [appUrl],
      bearer_methods_supported: ['header'],
      scopes_supported: OAUTH_SCOPES,
      resource_name: 'Anchor',
    };
  }
}
