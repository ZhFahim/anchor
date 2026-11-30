import {
  CanActivate,
  ExecutionContext,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ExtractJwt } from 'passport-jwt';
import type { Request } from 'express';
import { TokenResolverService } from '../token-resolver.service';
import { SessionCookieService } from '../session-cookie.service';
import { PrismaService } from '../../prisma/prisma.service';
import { UserStatus } from '../../generated/prisma/enums';

/**
 * Resolves the resource owner for the OAuth authorization/consent endpoints.
 * Accepts either a bearer credential (session JWT, PAT, or OAuth token — for
 * programmatic flows) or the browser session cookie (for a real browser
 * redirect). Both must map to an active user.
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
      if (user && user.status === UserStatus.active) {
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

    throw new UnauthorizedException('Unauthorized');
  }
}
