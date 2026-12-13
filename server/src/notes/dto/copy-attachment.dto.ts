import { IsOptional, IsUUID } from 'class-validator';

export class CopyAttachmentDto {
  @IsUUID('4')
  attachmentId: string;

  // The copy's id, so a repeated request returns the same copy.
  @IsUUID('4')
  @IsOptional()
  id?: string;
}
