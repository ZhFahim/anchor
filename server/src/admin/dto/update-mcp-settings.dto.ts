import { IsBoolean } from 'class-validator';

export class UpdateMcpSettingsDto {
  @IsBoolean()
  enabled: boolean;
}
