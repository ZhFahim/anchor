import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ExtractJwt } from 'passport-jwt';
import { ApiTokenScope, UserStatus } from '../generated/prisma/enums';
import {
  TokenResolverService,
  isScopeBoundAuth,
} from './token-resolver.service';
import { AuthenticatedRequest } from './authenticated-request';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';

const extractBearerToken = ExtractJwt.fromAuthHeaderAsBearerToken();

/** HTTP methods that mutate state; rejected for read-only API tokens. */
const WRITE_METHODS = new Set(['POST', 'PUT', 'PATCH', 'DELETE']);

@Injectable()
export class AuthGuard implements CanActivate {
  constructor(private readonly tokenResolver: TokenResolverService) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const request = context.switchToHttp().getRequest<AuthenticatedRequest>();
    const token = extractBearerToken(request);

    if (!token) {
      throw coded(
        new UnauthorizedException('Missing authentication token'),
        ErrorCode.TOKEN_MISSING,
      );
    }

    const user = await this.tokenResolver.resolveUser(token);

    if (!user) {
      throw coded(
        new UnauthorizedException('Invalid authentication token'),
        ErrorCode.TOKEN_INVALID,
      );
    }

    if (user.status !== UserStatus.active) {
      throw coded(
        new UnauthorizedException('Account pending approval'),
        ErrorCode.ACCOUNT_PENDING,
      );
    }

    request.user = user;
    this.enforceScope(request, user.apiTokenScope);
    return true;
  }

  private enforceScope(
    request: AuthenticatedRequest,
    scope: ApiTokenScope,
  ): void {
    if (!request.user || !isScopeBoundAuth(request.user)) return;

    if (scope === 'readOnly' && WRITE_METHODS.has(request.method)) {
      throw coded(
        new ForbiddenException(
          'API token is read-only; use a read-write token to modify data',
        ),
        ErrorCode.TOKEN_READ_ONLY,
      );
    }
  }
}
