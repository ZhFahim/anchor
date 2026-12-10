import { IsEnum } from 'class-validator';
import { TokenAccess } from '../../generated/prisma/enums';

export class SetApiTokenAccessDto {
  @IsEnum(TokenAccess)
  access: TokenAccess;
}
