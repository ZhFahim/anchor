import { Injectable } from '@nestjs/common';
import type { Prisma } from '../generated/prisma/client';
import { NoteState } from '../generated/prisma/enums';
import {
  NOTE_INCLUDE_ATTACHMENT_COUNT,
  NOTE_INCLUDE_SHARES,
  NOTE_INCLUDE_TAGS,
  NOTE_LIST_ORDER,
  noteAccessibleBy,
  noteArchiveInclude,
  notePinInclude,
  noteReminderInclude,
} from '../notes/constants/notes.constants';
import {
  transformNote,
  type TransformedNote,
} from '../notes/utils/note-transformer.util';
import { PrismaService } from '../prisma/prisma.service';
import { bodyText } from './note-body';

export type NotePlace = 'notes' | 'archive' | 'trash';

export interface NoteSearch {
  words: string[];
  tagId?: string;
  place: NotePlace;
  limit: number;
}

// The database matches against stored editor data, which also holds format
// names. Extra rows are fetched so those false matches can be dropped.
const OVERFETCH = 4;

/** Note search for AI apps: every word must appear in the title or the text. */
@Injectable()
export class NoteSearchService {
  constructor(private readonly prisma: PrismaService) {}

  async search(userId: string, search: NoteSearch): Promise<TransformedNote[]> {
    const place: Prisma.NoteWhereInput =
      search.place === 'trash'
        ? { userId, state: NoteState.trashed }
        : {
            ...noteAccessibleBy(userId),
            state: NoteState.active,
            archives:
              search.place === 'archive'
                ? { some: { userId } }
                : { none: { userId } },
          };

    const rows = await this.prisma.note.findMany({
      where: {
        AND: [
          place,
          ...(search.tagId ? [{ tags: { some: { id: search.tagId } } }] : []),
          ...search.words.map((word) => ({
            OR: [
              { title: { contains: word, mode: 'insensitive' as const } },
              { content: { contains: word, mode: 'insensitive' as const } },
            ],
          })),
        ],
      },
      include: {
        ...NOTE_INCLUDE_TAGS,
        ...NOTE_INCLUDE_SHARES,
        ...NOTE_INCLUDE_ATTACHMENT_COUNT,
        ...notePinInclude(userId),
        ...noteArchiveInclude(userId),
        ...noteReminderInclude(userId),
      },
      orderBy: NOTE_LIST_ORDER,
      take: search.words.length ? search.limit * OVERFETCH : search.limit,
    });

    const words = search.words.map((word) => word.toLowerCase());
    return rows
      .filter((row) => {
        if (!words.length) return true;
        const text = `${row.title}\n${bodyText(row.content)}`.toLowerCase();
        return words.every((word) => text.includes(word));
      })
      .slice(0, search.limit)
      .map((row) => transformNote(row, userId));
  }
}
