import { ExtractJwt, Strategy } from 'passport-jwt';
import { PassportStrategy } from '@nestjs/passport';
import { Inject, Injectable, UnauthorizedException } from '@nestjs/common';
import type { ConfigType } from '@nestjs/config';
import { PrismaService } from 'src/prisma/prisma.service';
import { AuthConfig } from '../config/configuration';
import { coded } from '../common/errors/coded';
import { ErrorCode } from '../common/errors/error-code';
import {
  hasSessionEnded,
  sessionCheckSelect,
  type SessionClaims,
} from './sessions/session-version';

@Injectable()
export class JwtStrategy extends PassportStrategy(Strategy) {
  constructor(
    @Inject(AuthConfig.KEY)
    authConfig: ConfigType<typeof AuthConfig>,
    private prisma: PrismaService,
  ) {
    super({
      jwtFromRequest: ExtractJwt.fromAuthHeaderAsBearerToken(),
      ignoreExpiration: false,
      secretOrKey: authConfig.jwtSecret,
    });
  }

  async validate(payload: { sub: string; kind?: string } & SessionClaims) {
    // Session cookies are browser credentials, not bearer access tokens.
    if (payload.kind === 'session') {
      throw coded(
        new UnauthorizedException('Invalid token'),
        ErrorCode.TOKEN_INVALID,
      );
    }
    const row = await this.prisma.user.findUnique({
      where: { id: payload.sub },
      select: {
        id: true,
        email: true,
        name: true,
        profileImage: true,
        isAdmin: true,
        status: true,
        createdAt: true,
        updatedAt: true,
        ...sessionCheckSelect(payload),
      },
    });

    if (!row) {
      throw coded(
        new UnauthorizedException('User not found'),
        ErrorCode.USER_NOT_FOUND,
      );
    }
    const { sessionVersion, refreshTokens, ...user } = row;

    if (hasSessionEnded(payload, { sessionVersion, refreshTokens })) {
      throw coded(
        new UnauthorizedException('Session ended'),
        ErrorCode.TOKEN_INVALID,
      );
    }

    // Reject pending users
    if (user.status === 'pending') {
      throw coded(
        new UnauthorizedException('Account pending approval'),
        ErrorCode.ACCOUNT_PENDING,
      );
    }

    return {
      ...user,
      sessionId: typeof payload.sid === 'string' ? payload.sid : undefined,
    };
  }
}
