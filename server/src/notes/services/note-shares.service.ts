import {
  Injectable,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { PrismaService } from '../../prisma/prisma.service';
import { ShareNoteDto } from '../dto/share-note.dto';
import { UpdateNoteSharePermissionDto } from '../dto/update-share-permission.dto';
import { NoteAccessService } from './note-access.service';
import {
  SyncEmitterService,
  noteEmissions,
  attachmentsEmissions,
} from '../../sync/sync-emitter.service';
import {
  SHARED_WITH_USER_SELECT,
  ERROR_MESSAGES,
} from '../constants/notes.constants';
import { reconcileUserTags } from '../utils/note-tags.util';
import { Prisma } from '../../generated/prisma/client';
import { coded } from '../../common/errors/coded';
import { ErrorCode } from '../../common/errors/error-code';

@Injectable()
export class NoteSharesService {
  constructor(
    private prisma: PrismaService,
    private noteAccessService: NoteAccessService,
    private syncEmitter: SyncEmitterService,
  ) {}

  async shareNote(ownerId: string, noteId: string, shareNoteDto: ShareNoteDto) {
    const { sharedWithUserId, permission } = shareNoteDto;

    await this.noteAccessService.verifyNoteOwnership(ownerId, noteId);

    if (sharedWithUserId === ownerId) {
      throw coded(
        new BadRequestException(ERROR_MESSAGES.CANNOT_SHARE_WITH_SELF),
        ErrorCode.CANNOT_SHARE_WITH_SELF,
      );
    }

    const user = await this.prisma.user.findUnique({
      where: { id: sharedWithUserId },
    });

    if (!user) {
      throw coded(
        new NotFoundException(ERROR_MESSAGES.USER_NOT_FOUND),
        ErrorCode.USER_NOT_FOUND,
      );
    }

    const existingShare = await this.prisma.noteShare.findUnique({
      where: {
        noteId_sharedWithUserId: {
          noteId,
          sharedWithUserId,
        },
      },
    });

    const writeShare = this.prisma.$transaction(async (tx) => {
      const written = existingShare
        ? await tx.noteShare.update({
            where: { id: existingShare.id },
            data: {
              permission,
              isDeleted: false, // Reactivate if it was soft-deleted
            },
            include: {
              sharedWithUser: {
                select: SHARED_WITH_USER_SELECT,
              },
            },
          })
        : await tx.noteShare.create({
            data: {
              noteId,
              sharedWithUserId,
              permission,
              sharedByUserId: ownerId,
            },
            include: {
              sharedWithUser: {
                select: SHARED_WITH_USER_SELECT,
              },
            },
          });

      // Resolved after the write so the new sharee is included; they also get
      // the attachments index for their first pull.
      const recipients = await this.syncEmitter.noteRecipients(tx, noteId);
      await this.syncEmitter.emit(tx, [
        ...noteEmissions(recipients, noteId),
        ...attachmentsEmissions([sharedWithUserId], noteId),
      ]);

      return written;
    });

    const share = await writeShare.catch(async (error: unknown) => {
      const isCreateRace =
        !existingShare &&
        error instanceof Prisma.PrismaClientKnownRequestError &&
        error.code === 'P2002';
      if (!isCreateRace) {
        throw error;
      }
      const racedShare = await this.prisma.noteShare.findUnique({
        where: { noteId_sharedWithUserId: { noteId, sharedWithUserId } },
        include: { sharedWithUser: { select: SHARED_WITH_USER_SELECT } },
      });
      if (!racedShare) {
        throw error;
      }
      return racedShare;
    });

    return {
      id: share.id,
      sharedWithUser: share.sharedWithUser,
      permission: share.permission,
      createdAt: share.createdAt.toISOString(),
      updatedAt: share.updatedAt.toISOString(),
    };
  }

  async getNoteShares(noteId: string, ownerId: string) {
    await this.noteAccessService.verifyNoteOwnership(ownerId, noteId);

    const shares = await this.prisma.noteShare.findMany({
      where: {
        noteId,
        isDeleted: false,
      },
      include: {
        sharedWithUser: {
          select: SHARED_WITH_USER_SELECT,
        },
      },
      orderBy: { createdAt: 'desc' },
    });

    // Transform to simplified format (remove noteId, sharedByUser)
    return shares.map((share) => ({
      id: share.id,
      sharedWithUser: share.sharedWithUser,
      permission: share.permission,
      createdAt: share.createdAt.toISOString(),
      updatedAt: share.updatedAt.toISOString(),
    }));
  }

  async updateNoteSharePermission(
    noteId: string,
    shareId: string,
    ownerId: string,
    updateDto: UpdateNoteSharePermissionDto,
  ) {
    await this.noteAccessService.verifyNoteOwnership(ownerId, noteId);

    const share = await this.prisma.noteShare.findUnique({
      where: { id: shareId },
    });

    if (!share || share.isDeleted) {
      throw coded(
        new NotFoundException(ERROR_MESSAGES.SHARE_NOT_FOUND),
        ErrorCode.SHARE_NOT_FOUND,
      );
    }

    if (share.noteId !== noteId) {
      throw coded(
        new NotFoundException(ERROR_MESSAGES.SHARE_NOT_FOUND),
        ErrorCode.SHARE_NOT_FOUND,
      );
    }

    const updated = await this.prisma.$transaction(async (tx) => {
      const written = await tx.noteShare.update({
        where: { id: shareId },
        data: { permission: updateDto.permission },
        include: {
          sharedWithUser: {
            select: SHARED_WITH_USER_SELECT,
          },
        },
      });
      const recipients = await this.syncEmitter.noteRecipients(tx, noteId);
      await this.syncEmitter.emit(tx, noteEmissions(recipients, noteId));
      return written;
    });

    return {
      id: updated.id,
      sharedWithUser: updated.sharedWithUser,
      permission: updated.permission,
      createdAt: updated.createdAt.toISOString(),
      updatedAt: updated.updatedAt.toISOString(),
    };
  }

  async revokeShare(noteId: string, shareId: string, ownerId: string) {
    await this.noteAccessService.verifyNoteOwnership(ownerId, noteId);

    const share = await this.prisma.noteShare.findUnique({
      where: { id: shareId },
    });

    if (!share || share.isDeleted) {
      throw coded(
        new NotFoundException(ERROR_MESSAGES.SHARE_NOT_FOUND),
        ErrorCode.SHARE_NOT_FOUND,
      );
    }

    if (share.noteId !== noteId) {
      throw coded(
        new NotFoundException(ERROR_MESSAGES.SHARE_NOT_FOUND),
        ErrorCode.SHARE_NOT_FOUND,
      );
    }

    await this.prisma.$transaction((tx) => this.endShare(tx, share));

    return { success: true };
  }

  async leaveShare(userId: string, noteId: string): Promise<void> {
    const share = await this.prisma.noteShare.findUnique({
      where: {
        noteId_sharedWithUserId: { noteId, sharedWithUserId: userId },
      },
    });
    if (!share || share.isDeleted) {
      return;
    }

    await this.prisma.$transaction((tx) => this.endShare(tx, share));
  }

  private async endShare(
    tx: Prisma.TransactionClient,
    share: { id: string; noteId: string; sharedWithUserId: string },
  ) {
    const { noteId, sharedWithUserId: userId } = share;

    await tx.noteShare.update({
      where: { id: share.id },
      data: { isDeleted: true },
    });

    // Their own pin, archive, reminder, place and tags go too, or they come
    // back on a re-share.
    await tx.notePin.deleteMany({ where: { noteId, userId } });
    await tx.notePosition.deleteMany({ where: { noteId, userId } });
    await tx.noteArchive.deleteMany({ where: { noteId, userId } });
    await tx.noteReminder.deleteMany({ where: { noteId, userId } });
    await reconcileUserTags(tx, noteId, userId, []);

    // The sharee gets a note remove; the rest re-pull so their share lists
    // stay fresh.
    const remaining = await this.syncEmitter.noteRecipients(tx, noteId);
    await this.syncEmitter.removeNote(
      tx,
      [userId],
      noteId,
      noteEmissions(remaining, noteId),
    );
  }
}
