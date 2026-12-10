import {
  Body,
  Controller,
  Delete,
  Get,
  Header,
  HttpCode,
  HttpStatus,
  NotFoundException,
  Param,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import type { Request } from 'express';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';
import { McpEnabledGuard } from '../../mcp/mcp-enabled.guard';
import { CurrentUser } from '../decorators/current-user.decorator';
import { JwtAuthGuard } from '../jwt-auth.guard';
import {
  AuthorizationDecisionDto,
  AuthorizationRequestDto,
} from './dto/authorization.dto';
import {
  OAuthAuthorizationService,
  type AuthorizationRequest,
} from './oauth-authorization.service';
import { OAuthClientService } from './oauth-client.service';
import { OAuthGrantService } from './oauth-grant.service';
import { OAuthTokenService } from './oauth-token.service';
import { OAuthError } from './oauth.error';

type Fields = Record<string, unknown>;

const text = (value: unknown): string | undefined =>
  typeof value === 'string' && value ? value : undefined;

/** Client credentials from the body, or from a Basic header (RFC 6749, 2.3.1). */
function clientCredentials(req: Request, body: Fields) {
  const [scheme, encoded] = (req.headers.authorization ?? '').split(' ');
  if (scheme?.toLowerCase() === 'basic' && encoded) {
    const decoded = Buffer.from(encoded, 'base64').toString('utf8');
    const colon = decoded.indexOf(':');
    if (colon !== -1) {
      try {
        return {
          clientId: decodeURIComponent(decoded.slice(0, colon)),
          clientSecret: decodeURIComponent(decoded.slice(colon + 1)),
        };
      } catch {
        throw new OAuthError('invalid_client', 'Client authentication failed');
      }
    }
  }
  return {
    clientId: text(body.client_id),
    clientSecret: text(body.client_secret),
  };
}

const requestOf = (dto: AuthorizationRequestDto): AuthorizationRequest => ({
  clientId: dto.client_id,
  redirectUri: dto.redirect_uri,
  responseType: dto.response_type,
  codeChallenge: dto.code_challenge,
  codeChallengeMethod: dto.code_challenge_method,
  scope: dto.scope,
  state: dto.state,
});

/**
 * The OAuth 2.1 server AI apps sign in through. The approval page itself is
 * the web app's /oauth/authorize; it calls the two `authorization` routes
 * with the signed-in session, so an API token can never approve an app.
 */
@Controller('api/oauth')
@UseGuards(McpEnabledGuard)
export class OAuthController {
  constructor(
    private readonly clients: OAuthClientService,
    private readonly authorization: OAuthAuthorizationService,
    private readonly tokens: OAuthTokenService,
    private readonly grants: OAuthGrantService,
  ) {}

  @Post('register')
  register(@Body() body: Fields) {
    return this.clients.register(body ?? {});
  }

  @Post('token')
  @HttpCode(HttpStatus.OK)
  @Header('Cache-Control', 'no-store')
  token(@Req() req: Request, @Body() body: Fields = {}) {
    return this.tokens.token({
      ...clientCredentials(req, body),
      grantType: text(body.grant_type),
      code: text(body.code),
      redirectUri: text(body.redirect_uri),
      codeVerifier: text(body.code_verifier),
      refreshToken: text(body.refresh_token),
    });
  }

  @Post('revoke')
  @HttpCode(HttpStatus.OK)
  async revoke(@Req() req: Request, @Body() body: Fields = {}) {
    await this.tokens.revoke({
      ...clientCredentials(req, body),
      token: text(body.token),
    });
    return {};
  }

  @Get('authorization')
  @UseGuards(JwtAuthGuard)
  describe(@Query() query: AuthorizationRequestDto) {
    return this.authorization.describe(requestOf(query));
  }

  @Post('authorization')
  @HttpCode(HttpStatus.OK)
  @UseGuards(JwtAuthGuard)
  decide(
    @CurrentUser('id') userId: string,
    @Body() dto: AuthorizationDecisionDto,
  ) {
    return this.authorization.decide(userId, {
      ...requestOf(dto),
      isAllowed: dto.isAllowed,
      access: dto.access,
    });
  }

  @Get('grants')
  @UseGuards(JwtAuthGuard)
  listGrants(@CurrentUser('id') userId: string) {
    return this.grants.list(userId);
  }

  @Delete('grants/:id')
  @HttpCode(HttpStatus.NO_CONTENT)
  @UseGuards(JwtAuthGuard)
  async removeGrant(
    @CurrentUser('id') userId: string,
    @Param('id') id: string,
  ): Promise<void> {
    if (!(await this.grants.remove(userId, id))) {
      throw coded(
        new NotFoundException('Connected app not found'),
        ErrorCode.OAUTH_GRANT_NOT_FOUND,
      );
    }
  }
}
