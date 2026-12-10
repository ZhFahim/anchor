import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { ExtractJwt } from 'passport-jwt';
import { TokenAccess, UserStatus } from '../generated/prisma/enums';
import { TokenResolverService } from './token-resolver.service';
import { AuthenticatedRequest } from './authenticated-request';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';

const extractBearerToken = ExtractJwt.fromAuthHeaderAsBearerToken();

/** Refused for a read-only API token. */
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

    if (
      user.apiTokenAccess === TokenAccess.readOnly &&
      WRITE_METHODS.has(request.method)
    ) {
      throw coded(
        new ForbiddenException('This API token can only read'),
        ErrorCode.TOKEN_READ_ONLY,
      );
    }

    request.user = user;
    return true;
  }
}
