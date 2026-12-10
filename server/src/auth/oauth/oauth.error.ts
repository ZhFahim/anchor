import { HttpException, HttpStatus } from '@nestjs/common';

export type OAuthErrorCode =
  | 'invalid_request'
  | 'invalid_client'
  | 'invalid_grant'
  | 'invalid_redirect_uri'
  | 'invalid_client_metadata'
  | 'unsupported_grant_type';

const STATUS: Partial<Record<OAuthErrorCode, HttpStatus>> = {
  invalid_client: HttpStatus.UNAUTHORIZED,
};

/** An error in the shape OAuth clients read (RFC 6749, section 5.2). */
export class OAuthError extends HttpException {
  constructor(error: OAuthErrorCode, description: string) {
    super(
      { error, error_description: description },
      STATUS[error] ?? HttpStatus.BAD_REQUEST,
    );
  }
}
