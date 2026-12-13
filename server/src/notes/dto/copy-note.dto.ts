import { IsOptional, IsUUID } from 'class-validator';

export class CopyNoteDto {
  // The copy's id, so a repeated request returns the same copy.
  @IsUUID()
  @IsOptional()
  id?: string;
}
