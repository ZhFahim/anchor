import {
  IsIn,
  IsNotEmpty,
  IsOptional,
  IsString,
  MaxLength,
} from 'class-validator';
import {
  TWO_FACTOR_POLICIES,
  type TwoFactorPolicy,
} from '../two-factor.constants';

export class ChallengeDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(200)
  challenge: string;
}

export class LoginTwoFactorDto extends ChallengeDto {
  @IsOptional()
  @IsString()
  @MaxLength(32)
  code?: string;

  @IsOptional()
  @IsString()
  @MaxLength(32)
  recoveryCode?: string;
}

export class EnrollEnableDto extends ChallengeDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(32)
  code: string;
}

export class SetupTotpDto {
  /** Checked by the service, like deleting the account: a missing one is wrong. */
  @IsOptional()
  @IsString()
  password?: string;

  @IsOptional()
  @IsString()
  @MaxLength(32)
  code?: string;

  @IsOptional()
  @IsString()
  @MaxLength(32)
  recoveryCode?: string;
}

export class EnableTotpDto {
  @IsString()
  @IsNotEmpty()
  @MaxLength(32)
  code: string;
}

export class DisableTotpDto {
  @IsString()
  @IsNotEmpty()
  password: string;

  @IsOptional()
  @IsString()
  @MaxLength(32)
  code?: string;

  @IsOptional()
  @IsString()
  @MaxLength(32)
  recoveryCode?: string;
}

export class RegenerateRecoveryCodesDto {
  @IsString()
  @IsNotEmpty()
  password: string;

  @IsString()
  @IsNotEmpty()
  @MaxLength(32)
  code: string;
}

export class UpdateTwoFactorPolicyDto {
  @IsIn(TWO_FACTOR_POLICIES)
  policy: TwoFactorPolicy;
}
