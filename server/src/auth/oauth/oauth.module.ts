import { Module } from '@nestjs/common';
import { McpSettingsModule } from '../../mcp/mcp-settings.module';
import { PrismaModule } from '../../prisma/prisma.module';
import { AuthModule } from '../auth.module';
import { OAuthAuthorizationService } from './oauth-authorization.service';
import { OAuthClientService } from './oauth-client.service';
import { OAuthController } from './oauth.controller';
import { OAuthGrantService } from './oauth-grant.service';
import { OAuthTokenService } from './oauth-token.service';
import { OAuthWellKnownController } from './oauth-well-known.controller';

@Module({
  imports: [PrismaModule, AuthModule, McpSettingsModule],
  controllers: [OAuthController, OAuthWellKnownController],
  providers: [
    OAuthClientService,
    OAuthAuthorizationService,
    OAuthGrantService,
    OAuthTokenService,
  ],
  exports: [OAuthClientService, OAuthGrantService],
})
export class OAuthModule {}
