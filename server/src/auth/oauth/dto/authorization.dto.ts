import {
  IsBoolean,
  IsEnum,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';
import { TokenAccess } from '../../../generated/prisma/enums';
import { OAUTH_REDIRECT_URI_MAX_LENGTH } from '../oauth.constants';

const PARAM_MAX_LENGTH = 2000;

/** The parameters an app puts on the approval page's address (RFC 6749). */
export class AuthorizationRequestDto {
  @IsString()
  @MaxLength(PARAM_MAX_LENGTH)
  client_id: string;

  @IsString()
  @MaxLength(OAUTH_REDIRECT_URI_MAX_LENGTH)
  redirect_uri: string;

  @IsOptional()
  @IsString()
  @MaxLength(PARAM_MAX_LENGTH)
  response_type?: string;

  @IsOptional()
  @IsString()
  @MaxLength(PARAM_MAX_LENGTH)
  code_challenge?: string;

  @IsOptional()
  @IsString()
  @MaxLength(PARAM_MAX_LENGTH)
  code_challenge_method?: string;

  @IsOptional()
  @IsString()
  @MaxLength(PARAM_MAX_LENGTH)
  scope?: string;

  @IsOptional()
  @IsString()
  @MaxLength(PARAM_MAX_LENGTH)
  state?: string;
}

export class AuthorizationDecisionDto extends AuthorizationRequestDto {
  @IsBoolean()
  isAllowed: boolean;

  @IsOptional()
  @IsEnum(TokenAccess)
  access?: TokenAccess;
}
