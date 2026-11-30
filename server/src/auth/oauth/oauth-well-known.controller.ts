import { Controller, Get, UseGuards } from '@nestjs/common';
import { OAuthMetadataService } from './oauth-metadata.service';
import { OAuthKeysService } from './oauth-keys.service';
import { McpEnabledGuard } from '../../mcp/mcp-enabled.guard';

/**
 * RFC 8414 / RFC 9728 / RFC 7517 discovery documents, served at the issuer
 * ROOT (not under /api/oauth) because that is where conformant clients look:
 *   - GET /.well-known/oauth-authorization-server
 *   - GET /.well-known/oauth-protected-resource
 *   - GET /.well-known/jwks.json
 */
@Controller('.well-known')
@UseGuards(McpEnabledGuard)
export class OAuthWellKnownController {
  constructor(
    private readonly metadata: OAuthMetadataService,
    private readonly keys: OAuthKeysService,
  ) {}

  @Get('oauth-authorization-server')
  authorizationServer() {
    return this.metadata.serverMetadata();
  }

  @Get('oauth-protected-resource')
  protectedResource() {
    return this.metadata.resourceMetadata();
  }

  @Get('jwks.json')
  async jwks() {
    const key = await this.keys.publicJwk();
    return { keys: [key] };
  }
}
