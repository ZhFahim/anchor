import { beforeEach, describe, it, expect, vi } from 'vitest';
import { NotesService } from './notes.service';
import { NoteAccessService } from './note-access.service';
import { NoteAttachmentsService } from './note-attachments.service';
import { NoteSharesService } from './note-shares.service';
import { PrismaService } from '../../prisma/prisma.service';
import {
  createMockSyncEmitter,
  createMockNoteRevisions,
  asSyncEmitter,
  asNoteRevisions,
} from '../../../test/sync-mocks';

describe('NotesService.listReminders', () => {
  let prisma: { noteReminder: { findMany: ReturnType<typeof vi.fn> } };
  let service: NotesService;

  beforeEach(() => {
    prisma = {
      noteReminder: {
        findMany: vi.fn().mockResolvedValue([]),
      },
    };
    service = new NotesService(
      prisma as unknown as PrismaService,
      {} as unknown as NoteAccessService,
      {} as unknown as NoteAttachmentsService,
      {} as unknown as NoteSharesService,
      asSyncEmitter(createMockSyncEmitter()),
      asNoteRevisions(createMockNoteRevisions()),
    );
  });

  it('lists the reminders on notes that are not in the trash', async () => {
    prisma.noteReminder.findMany.mockResolvedValue([
      {
        noteId: 'n1',
        remindAt: '2026-10-01T09:00',
        recurrence: 'daily',
        note: { title: 'Groceries' },
      },
    ]);

    const rows = await service.listReminders('u1');

    expect(prisma.noteReminder.findMany).toHaveBeenCalledWith(
      expect.objectContaining({
        where: { userId: 'u1', note: { state: 'active' } },
        orderBy: { remindAt: 'asc' },
      }),
    );
    expect(rows).toEqual([
      {
        noteId: 'n1',
        title: 'Groceries',
        remindAt: '2026-10-01T09:00',
        recurrence: 'daily',
      },
    ]);
  });

  it('returns an empty array when the user has no reminders', async () => {
    await expect(service.listReminders('u1')).resolves.toEqual([]);
  });
});
