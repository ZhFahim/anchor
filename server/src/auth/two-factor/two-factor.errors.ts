import {
  BadRequestException,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';

export const challengeExpired = () =>
  coded(
    new UnauthorizedException('Challenge expired'),
    ErrorCode.TWO_FACTOR_CHALLENGE_EXPIRED,
  );

export const setupNotStarted = () =>
  coded(
    new BadRequestException('Start the setup first'),
    ErrorCode.TWO_FACTOR_SETUP_NOT_STARTED,
  );

export const totpUnavailable = () =>
  coded(
    new BadRequestException(
      'Authenticator apps are not available on this server',
    ),
    ErrorCode.TWO_FACTOR_UNAVAILABLE,
  );

/** The account has an authenticator the server's key can't read. */
export const keyUnusable = () =>
  coded(
    new ServiceUnavailableException(
      'Two-factor is on for this account, but TOTP_ENCRYPTION_KEY is missing or has changed on the server.',
    ),
    ErrorCode.TWO_FACTOR_KEY_MISSING,
  );
