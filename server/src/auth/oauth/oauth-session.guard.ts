import { CanActivate, ExecutionContext, Injectable } from '@nestjs/common';
import { ExtractJwt } from 'passport-jwt';
import type { Request } from 'express';
import { TokenResolverService } from '../token-resolver.service';
import { SessionCookieService } from '../session-cookie.service';
import { PrismaService } from '../../prisma/prisma.service';
import { UserStatus } from '../../generated/prisma/enums';

/**
 * Resolves the resource owner for the OAuth authorization/consent endpoints and
 * attaches `req.user`. It never throws or writes a response — the controller
 * decides whether to render the consent screen, redirect to login, or 401.
 *
 * - A bearer credential is accepted only when it is a full-access session JWT
 *   (`authMethod === 'jwt'`); PATs and OAuth access tokens must NOT be able to
 *   approve a new OAuth grant (privilege escalation).
 * - A browser session cookie is accepted for a top-level browser redirect.
 */
@Injectable()
export class OAuthSessionGuard implements CanActivate {
  constructor(
    private readonly tokenResolver: TokenResolverService,
    private readonly sessionCookie: SessionCookieService,
    private readonly prisma: PrismaService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest<Request>();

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
        }
      }
    }

    return true;
  }
}
