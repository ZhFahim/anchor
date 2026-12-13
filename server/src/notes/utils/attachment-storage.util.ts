import { BadRequestException, Logger } from '@nestjs/common';
import * as crypto from 'crypto';
import * as fs from 'fs/promises';
import * as path from 'path';
import { AttachmentType } from 'src/generated/prisma/enums';
import {
  ATTACHMENT_ALLOWED_MIME_TYPES,
  ATTACHMENT_MAX_FILE_SIZE,
} from '../constants/notes.constants';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';

const NOTE_FOLDER_NAME = /^[\w-]+$/;

/** Throws for an id that could point outside the attachments folder. */
export function noteAttachmentDir(
  attachmentsDir: string,
  noteId: string,
): string {
  if (!NOTE_FOLDER_NAME.test(noteId)) {
    throw coded(
      new BadRequestException('Invalid note id'),
      ErrorCode.NOTE_ID_INVALID,
    );
  }
  return path.join(attachmentsDir, noteId);
}

/** Never throws; a failure is logged. */
export async function removeNoteAttachmentDir(
  attachmentsDir: string,
  noteId: string,
  logger: Logger,
): Promise<void> {
  try {
    await fs.rm(noteAttachmentDir(attachmentsDir, noteId), {
      recursive: true,
      force: true,
    });
  } catch (error) {
    logger.error(
      `Failed to delete the attachments of note ${noteId}: ${String(error)}`,
    );
  }
}

export function assertValidAttachmentFile(file?: Express.Multer.File): void {
  if (!file) {
    throw coded(
      new BadRequestException('No file provided'),
      ErrorCode.FILE_MISSING,
    );
  }
  if (!ATTACHMENT_ALLOWED_MIME_TYPES.has(file.mimetype)) {
    throw coded(
      new BadRequestException(`File type ${file.mimetype} is not allowed`),
      ErrorCode.FILE_TYPE_NOT_ALLOWED,
      { type: file.mimetype },
    );
  }
  if (file.size > ATTACHMENT_MAX_FILE_SIZE) {
    throw coded(
      new BadRequestException(
        `File size exceeds ${ATTACHMENT_MAX_FILE_SIZE / 1024 / 1024}MB limit`,
      ),
      ErrorCode.FILE_TOO_LARGE,
      { limitMb: ATTACHMENT_MAX_FILE_SIZE / 1024 / 1024 },
    );
  }
}

export function attachmentTypeForMime(mimeType: string): AttachmentType {
  return mimeType.startsWith('image/')
    ? AttachmentType.image
    : AttachmentType.audio;
}

const newStoredFilename = (name: string) =>
  `${crypto.randomUUID()}-${Date.now()}${path.extname(name).toLowerCase()}`;

export async function writeAttachmentFile(
  noteDir: string,
  originalName: string,
  data: Buffer,
): Promise<{ storedFilename: string; filePath: string }> {
  await fs.mkdir(noteDir, { recursive: true });

  const storedFilename = newStoredFilename(originalName);
  const filePath = path.join(noteDir, storedFilename);

  await fs.writeFile(filePath, data);
  return { storedFilename, filePath };
}

/** Throws ENOENT when the original file is missing. */
export async function copyAttachmentFile(
  fromNoteDir: string,
  storedFilename: string,
  toNoteDir: string,
): Promise<{ storedFilename: string; filePath: string }> {
  await fs.mkdir(toNoteDir, { recursive: true });

  const copiedFilename = newStoredFilename(storedFilename);
  const filePath = path.join(toNoteDir, copiedFilename);

  await fs.copyFile(
    path.join(fromNoteDir, storedFilename),
    filePath,
    fs.constants.COPYFILE_FICLONE,
  );
  return { storedFilename: copiedFilename, filePath };
}

export const isFileMissing = (error: unknown) =>
  (error as NodeJS.ErrnoException)?.code === 'ENOENT';
