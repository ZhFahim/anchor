import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import type { Request, Response } from 'express';
import { ExtractJwt } from 'passport-jwt';
import { OAuthGrantService } from '../auth/oauth/oauth-grant.service';
import { TokenResolverService } from '../auth/token-resolver.service';
import { AppConfig } from '../config/configuration';
import { UserStatus } from '../generated/prisma/enums';
import { MCP_PATH } from './mcp.constants';
import type { McpUser } from './tools/tool';

const bearerToken = ExtractJwt.fromAuthHeaderAsBearerToken();

export interface McpRequest extends Request {
  mcpUser?: McpUser;
}

/**
 * Lets an AI app in with an access token from the sign-in flow or with the
 * person's API token. A refusal tells the app where to start signing in
 * (RFC 9728).
 */
@Injectable()
export class McpAuthGuard implements CanActivate {
  constructor(
    private readonly grants: OAuthGrantService,
    private readonly tokenResolver: TokenResolverService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const http = context.switchToHttp();
    const request = http.getRequest<McpRequest>();
    const token = bearerToken(request);
    const user = token ? await this.resolve(token) : null;

    if (!user) {
      http
        .getResponse<Response>()
        .setHeader(
          'WWW-Authenticate',
          `Bearer resource_metadata="${this.appConfig.appUrl}/.well-known/oauth-protected-resource${MCP_PATH}"`,
        );
      throw new UnauthorizedException(
        token ? 'Invalid or expired token' : 'Sign in to continue',
      );
    }
    request.mcpUser = user;
    return true;
  }

  private async resolve(token: string): Promise<McpUser | null> {
    if (OAuthGrantService.isAccessToken(token)) {
      return this.grants.resolve(token);
    }
    const user = await this.tokenResolver.resolveUser(token);
    // A sign-in session is for the apps, not for connecting an AI app.
    if (!user?.apiTokenAccess || user.status !== UserStatus.active) return null;
    return { userId: user.id, access: user.apiTokenAccess };
  }
}
