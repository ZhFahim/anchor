import {
  CanActivate,
  ExecutionContext,
  Inject,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { ExtractJwt } from 'passport-jwt';
import type { Request, Response } from 'express';
import { TokenResolverService } from '../token-resolver.service';
import { SessionCookieService } from '../session-cookie.service';
import { PrismaService } from '../../prisma/prisma.service';
import { UserStatus } from '../../generated/prisma/enums';
import { AppConfig } from '../../config/configuration';

/**
 * Resolves the resource owner for the OAuth authorization/consent endpoints.
 *
 * - A bearer credential is accepted only when it is a full-access session JWT
 *   (`authMethod === 'jwt'`); PATs and OAuth access tokens must NOT be able to
 *   approve a new OAuth grant (privilege escalation).
 * - A browser session cookie is accepted for a top-level browser redirect.
 * - An unauthenticated browser navigation to the consent screen is redirected
 *   to the login page (with a return URL) rather than returning raw JSON 401.
 */
@Injectable()
export class OAuthSessionGuard implements CanActivate {
  constructor(
    private readonly tokenResolver: TokenResolverService,
    private readonly sessionCookie: SessionCookieService,
    private readonly prisma: PrismaService,
    @Inject(AppConfig.KEY)
    private readonly appConfig: ConfigType<typeof AppConfig>,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest<Request>();
    const res = context.switchToHttp().getResponse<Response>();

    const bearer = ExtractJwt.fromAuthHeaderAsBearerToken()(req);
    if (bearer) {
      const user = await this.tokenResolver.resolveUser(bearer);
      if (
        user &&
        user.authMethod === 'jwt' &&
        user.status === UserStatus.active
      ) {
        (req as unknown as { user: unknown }).user = { id: user.id };
        return true;
      }
    }

    const cookie = this.sessionCookie.extract(req);
    if (cookie) {
      const session = this.sessionCookie.verify(cookie);
      if (session) {
        const user = await this.prisma.user.findUnique({
          where: { id: session.userId },
          select: { id: true, status: true },
        });
        if (user && user.status === UserStatus.active) {
          (req as unknown as { user: unknown }).user = { id: user.id };
          return true;
        }
      }
    }

    // A browser navigation to the consent screen should land on the login page
    // so the user can sign in and continue the OAuth flow.
    if (req.method === 'GET') {
      const returnTo = encodeURIComponent(
        `${this.appConfig.appUrl}${req.originalUrl}`,
      );
      res.redirect(302, `${this.appConfig.appUrl}/login?returnTo=${returnTo}`);
      return false;
    }

    throw new UnauthorizedException('Unauthorized');
  }
}
