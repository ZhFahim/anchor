import { ConflictException } from '@nestjs/common';
import { z } from 'zod';
import { NoteState } from '../../generated/prisma/enums';
import type { TransformedNote } from '../../notes/utils/note-transformer.util';
import {
  REMINDER_WALL_CLOCK,
  SyncReminderRecurrence,
} from '../../sync/dto/sync-request.dto';
import {
  MCP_SEARCH_DEFAULT_LIMIT,
  MCP_SEARCH_MAX_LIMIT,
  MCP_SEARCH_QUERY_MAX_LENGTH,
} from '../mcp.constants';
import {
  applyLineEdits,
  bodyLines,
  LineEditError,
  linesToContent,
  markdownToContent,
  numberedBody,
  type LineEdit,
} from '../note-body';
import {
  accessOf,
  BACKGROUND_NAMES,
  BACKGROUNDS,
  backgroundOf,
  cleanTagName,
  findTag,
  noteRow,
  reminderOf,
  sizeOf,
  tagIdsFor,
  tagNames,
  titleOf,
} from './note-format';
import { defineTool, ToolError, type ToolContext } from './tool';

const LINES_PER_READ = 400;
// A longer note is not echoed back after an edit.
const ECHO_MAX_LINES = 150;
const TITLE_MAX_LENGTH = 500;
const BODY_MAX_LENGTH = 500_000;
const TAG_NAME_MAX_LENGTH = 50;

const noteId = z.string().min(1).describe('The id of the note.');
const tagName = z.string().min(1).max(TAG_NAME_MAX_LENGTH);

const BODY_FORMAT =
  'Markdown: # headings (up to three levels), **bold**, *italic*, ~~strike~~, ==highlight==, `inline code`, [links](https://example.com), > quotes, ``` code blocks, "- " and "1. " lists nested with four spaces, and "- [ ] " / "- [x] " checklist items.';

async function describeNote(
  context: ToolContext,
  note: TransformedNote,
  startLine = 1,
): Promise<string> {
  const names = await tagNames(context);
  const tags = note.tagIds.flatMap((id) => names.get(id) ?? []);
  const state = [
    note.state === NoteState.trashed ? 'in the trash' : null,
    note.isArchived ? 'archived' : null,
    note.isPinned ? 'pinned' : null,
  ].filter(Boolean);

  const head = [
    `Title: ${titleOf(note)}`,
    `Id: ${note.id}`,
    `Version: ${note.version}`,
    tags.length ? `Tags: ${tags.join(', ')}` : null,
    state.length ? `State: ${state.join(', ')}` : null,
    backgroundOf(note) ? `Background: ${backgroundOf(note)}` : null,
    reminderOf(note) ? `Reminder: ${reminderOf(note)}` : null,
    accessOf(note) ? `Sharing: ${accessOf(note)}` : null,
  ].filter(Boolean);

  if (note.attachmentCount) {
    const files = await context.attachments.findAll(context.userId, note.id);
    head.push(
      'Attachments:',
      ...files.map(
        (file) =>
          `- ${file.originalFilename} (${file.type}, ${sizeOf(file.fileSize)}, id: ${file.id})`,
      ),
    );
  }

  const lines = bodyLines(note.content);
  if (lines.length === 0)
    return [...head, '', 'The note has no text.'].join('\n');
  if (startLine > lines.length) {
    throw new ToolError(`The note has only ${lines.length} lines.`);
  }
  const endLine = Math.min(lines.length, startLine + LINES_PER_READ - 1);
  const more =
    endLine < lines.length
      ? ` Call get_note again with start_line ${endLine + 1} for the rest.`
      : '';
  return [
    ...head,
    '',
    `Lines ${startLine} to ${endLine} of ${lines.length}:${more}`,
    numberedBody(lines, startLine, endLine),
  ].join('\n');
}

export const searchNotes = defineTool({
  name: 'search_notes',
  title: 'Search notes',
  description:
    'Find notes by words in their title or text, or list the most recently changed notes when no query is given. Every word of the query must appear. Returns ids, titles and a short excerpt; use get_note to read one.',
  input: {
    query: z
      .string()
      .max(MCP_SEARCH_QUERY_MAX_LENGTH)
      .optional()
      .describe('Words to look for. Leave out to list recent notes.'),
    tag: tagName.optional().describe('Only notes with this tag (its name).'),
    in: z
      .enum(['notes', 'archive', 'trash'])
      .optional()
      .describe('Where to look. Default "notes".'),
    limit: z
      .number()
      .int()
      .min(1)
      .max(MCP_SEARCH_MAX_LIMIT)
      .optional()
      .describe(
        `How many notes to return. Default ${MCP_SEARCH_DEFAULT_LIMIT}.`,
      ),
  },
  writes: false,
  async run(input, context) {
    const words = (input.query ?? '').split(/\s+/).filter(Boolean);
    const tag = input.tag ? await findTag(context, input.tag) : undefined;
    const limit = input.limit ?? MCP_SEARCH_DEFAULT_LIMIT;
    const notes = await context.search.search(context.userId, {
      words,
      tagId: tag?.id,
      place: input.in ?? 'notes',
      limit,
    });
    if (notes.length === 0) return 'No notes found.';
    const names = await tagNames(context);
    const count =
      notes.length === limit
        ? `The first ${limit} notes, newest first:`
        : `${notes.length} note${notes.length === 1 ? '' : 's'}, newest first:`;
    return [count, ...notes.map((note) => noteRow(note, names, words))].join(
      '\n',
    );
  },
});

export const getNote = defineTool({
  name: 'get_note',
  title: 'Read a note',
  description:
    'Read one note: its title, tags, state, attachments and text. The text is Markdown with a line number in front of every line ("12| text"); the numbers are what edit_note takes and are not part of the note. The version is needed to edit the note.',
  input: {
    id: noteId,
    start_line: z
      .number()
      .int()
      .min(1)
      .optional()
      .describe('First line to return, for a long note. Default 1.'),
  },
  writes: false,
  async run(input, context) {
    const note = await context.notes.findOne(context.userId, input.id);
    return describeNote(context, note, input.start_line);
  },
});

export const createNote = defineTool({
  name: 'create_note',
  title: 'Create a note',
  description: `Create a note. The body is ${BODY_FORMAT}`,
  input: {
    title: z
      .string()
      .max(TITLE_MAX_LENGTH)
      .describe('The title. May be empty.'),
    body: z
      .string()
      .max(BODY_MAX_LENGTH)
      .optional()
      .describe('The text of the note, in Markdown.'),
    tags: z
      .array(tagName)
      .max(20)
      .optional()
      .describe('Tag names. A tag that does not exist yet is created.'),
    pinned: z.boolean().optional().describe('Pin the note to the top.'),
  },
  writes: true,
  async run(input, context) {
    const tagIds = input.tags?.length
      ? await tagIdsFor(context, input.tags)
      : undefined;
    const note = await context.notes.create(context.userId, {
      title: input.title.trim(),
      content: markdownToContent(input.body ?? ''),
      ...(tagIds ? { tagIds } : {}),
      ...(input.pinned ? { isPinned: true } : {}),
    });
    return `Created "${titleOf(note)}". Id: ${note.id}. Version: ${note.version}.`;
  },
});

const lineEdit = z.object({
  action: z
    .enum(['replace', 'insert', 'delete'])
    .describe(
      '"replace" swaps lines for new text, "insert" adds text after a line, "delete" removes lines.',
    ),
  line: z
    .number()
    .int()
    .min(0)
    .describe(
      'The line number from get_note. For "insert", the text goes after this line; 0 puts it at the top.',
    ),
  end_line: z
    .number()
    .int()
    .min(1)
    .optional()
    .describe(
      'Last line of a range to replace or delete. Leave out for one line.',
    ),
  text: z
    .string()
    .max(BODY_MAX_LENGTH)
    .optional()
    .describe(
      'The new text in Markdown, without line numbers. May hold several lines. Needed for "replace" and "insert".',
    ),
});

function toLineEdit(edit: z.infer<typeof lineEdit>): LineEdit {
  if (edit.action === 'delete') {
    return { action: 'delete', line: edit.line, endLine: edit.end_line };
  }
  if (edit.text === undefined) {
    throw new ToolError(`A "${edit.action}" edit needs text.`);
  }
  return edit.action === 'insert'
    ? { action: 'insert', afterLine: edit.line, text: edit.text }
    : {
        action: 'replace',
        line: edit.line,
        endLine: edit.end_line,
        text: edit.text,
      };
}

const staleVersion = (current: number) =>
  new ToolError(
    `The note has changed since you read it (it is now version ${current}). Read it again with get_note, then redo the edit with the new line numbers and version.`,
  );

export const editNote = defineTool({
  name: 'edit_note',
  title: 'Edit a note',
  description: `Change a note's title or text. Read the note with get_note first and pass the version it gave: the edit is refused when the note has changed since. Prefer "edits", which change only the lines you name and leave the rest of the note untouched; all line numbers in one call refer to the note as you read it. Use "body" only to rewrite the whole note. The text before the edit is kept in the note's history. Text is ${BODY_FORMAT}`,
  input: {
    id: noteId,
    version: z.number().int().min(1).describe('The version get_note returned.'),
    title: z.string().max(TITLE_MAX_LENGTH).optional().describe('A new title.'),
    edits: z
      .array(lineEdit)
      .min(1)
      .max(200)
      .optional()
      .describe('Changes to lines of the text.'),
    body: z
      .string()
      .max(BODY_MAX_LENGTH)
      .optional()
      .describe('New text for the whole note, replacing all of it.'),
  },
  writes: true,
  async run(input, context) {
    if (input.edits && input.body !== undefined) {
      throw new ToolError('Send either "edits" or "body", not both.');
    }
    if (!input.edits && input.body === undefined && input.title === undefined) {
      throw new ToolError('Nothing to change: send a title, edits or a body.');
    }

    const note = await context.notes.findOne(context.userId, input.id);
    if (note.state !== NoteState.active) {
      throw new ToolError(
        'The note is in the trash. Restore it with restore_note before editing.',
      );
    }
    if (note.version !== input.version) throw staleVersion(note.version);

    let content: string | undefined;
    if (input.body !== undefined) {
      content = markdownToContent(input.body);
    } else if (input.edits) {
      try {
        content = linesToContent(
          applyLineEdits(bodyLines(note.content), input.edits.map(toLineEdit)),
        );
      } catch (error) {
        if (error instanceof LineEditError) throw new ToolError(error.message);
        throw error;
      }
    }

    let saved: TransformedNote;
    try {
      saved = await context.notes.update(context.userId, input.id, {
        ...(input.title !== undefined ? { title: input.title.trim() } : {}),
        ...(content !== undefined ? { content } : {}),
        baseVersion: note.version,
        // Always keep the text from before an AI edit.
        replacesOtherEdit: true,
      });
    } catch (error) {
      if (error instanceof ConflictException) {
        const current = await context.notes.findOne(context.userId, input.id);
        throw staleVersion(current.version);
      }
      throw error;
    }

    const lines = bodyLines(saved.content);
    if (content === undefined || lines.length > ECHO_MAX_LINES) {
      return `Saved. The note is now version ${saved.version}. Line numbers may have changed: read it again before another edit.`;
    }
    return [
      `Saved. The note is now version ${saved.version} and reads:`,
      numberedBody(lines),
    ].join('\n');
  },
});

export const organizeNote = defineTool({
  name: 'organize_note',
  title: 'Organize a note',
  description:
    'Pin or unpin a note, archive it or take it out of the archive, change its background, add or remove tags, and set or remove its reminder. The text of the note is not changed.',
  input: {
    id: noteId,
    pinned: z.boolean().optional().describe('Pin (true) or unpin (false).'),
    archived: z
      .boolean()
      .optional()
      .describe('Archive (true) or move back to the notes (false).'),
    background: z
      .enum([...BACKGROUND_NAMES, 'none'])
      .optional()
      .describe(
        'A color (yellow to green) or a pattern (dots to code) shown behind the note, or "none" for the plain background.',
      ),
    add_tags: z
      .array(tagName)
      .max(20)
      .optional()
      .describe('Tag names to add. A tag that does not exist yet is created.'),
    remove_tags: z
      .array(tagName)
      .max(20)
      .optional()
      .describe('Tag names to take off the note.'),
    reminder_at: z
      .string()
      .optional()
      .describe(
        'When to remind, in the person\'s local time as "YYYY-MM-DDTHH:mm", or "none" to remove the reminder.',
      ),
    reminder_repeat: z
      .enum(SyncReminderRecurrence)
      .optional()
      .describe('How the reminder repeats. Default "none".'),
  },
  writes: true,
  async run(input, context) {
    const { reminder_at: reminderAt } = input;
    if (
      reminderAt !== undefined &&
      reminderAt !== 'none' &&
      !REMINDER_WALL_CLOCK.test(reminderAt)
    ) {
      throw new ToolError(
        'reminder_at must look like "2026-01-31T09:00", or be "none".',
      );
    }
    if (input.reminder_repeat && (!reminderAt || reminderAt === 'none')) {
      throw new ToolError('reminder_repeat needs reminder_at.');
    }

    const note = await context.notes.findOne(context.userId, input.id);
    if (note.state !== NoteState.active) {
      throw new ToolError(
        'The note is in the trash. Restore it with restore_note first.',
      );
    }
    if (input.background !== undefined && note.permission === 'viewer') {
      throw new ToolError(
        'This note is shared with the person to view only, so its background cannot be changed.',
      );
    }

    let tagIds: string[] | undefined;
    if (input.add_tags?.length || input.remove_tags?.length) {
      const names = await tagNames(context);
      const removed = new Set(
        (input.remove_tags ?? []).map((name) =>
          cleanTagName(name).toLowerCase(),
        ),
      );
      const kept = note.tagIds.filter(
        (id) => !removed.has((names.get(id) ?? '').toLowerCase()),
      );
      const added = await tagIdsFor(context, input.add_tags ?? []);
      tagIds = [...new Set([...kept, ...added])];
    }

    const changes = {
      ...(input.pinned !== undefined ? { isPinned: input.pinned } : {}),
      ...(input.archived !== undefined ? { isArchived: input.archived } : {}),
      ...(input.background !== undefined
        ? {
            background:
              input.background === 'none'
                ? null
                : BACKGROUNDS[input.background],
          }
        : {}),
      ...(tagIds ? { tagIds } : {}),
      ...(reminderAt !== undefined
        ? {
            reminder:
              reminderAt === 'none'
                ? null
                : {
                    remindAt: reminderAt,
                    recurrence:
                      input.reminder_repeat ?? SyncReminderRecurrence.none,
                  },
          }
        : {}),
    };
    if (Object.keys(changes).length === 0) {
      throw new ToolError('Nothing to change.');
    }

    const saved = await context.notes.update(context.userId, input.id, changes);
    const names = await tagNames(context);
    const tags = saved.tagIds.flatMap((id) => names.get(id) ?? []);
    return [
      `Saved "${titleOf(saved)}".`,
      `Pinned: ${saved.isPinned ? 'yes' : 'no'}.`,
      `Archived: ${saved.isArchived ? 'yes' : 'no'}.`,
      `Background: ${backgroundOf(saved) ?? 'none'}.`,
      `Tags: ${tags.length ? tags.join(', ') : 'none'}.`,
      `Reminder: ${reminderOf(saved) ?? 'none'}.`,
    ].join(' ');
  },
});

export const trashNote = defineTool({
  name: 'trash_note',
  title: 'Move a note to the trash',
  description:
    'Move a note to the trash. It stays there for 30 days and can be brought back with restore_note. Only the owner of a note can do this.',
  input: { id: noteId },
  writes: true,
  async run(input, context) {
    const note = await context.notes.findOne(context.userId, input.id);
    if (note.permission !== 'owner') {
      throw new ToolError(
        'This note is shared with the person, so it is not theirs to delete.',
      );
    }
    if (note.state !== NoteState.active)
      return 'The note is already in the trash.';
    await context.notes.remove(context.userId, input.id);
    return `Moved "${titleOf(note)}" to the trash.`;
  },
});

export const restoreNote = defineTool({
  name: 'restore_note',
  title: 'Restore a note from the trash',
  description: 'Bring a note back from the trash.',
  input: { id: noteId },
  writes: true,
  async run(input, context) {
    const note = await context.notes.restore(context.userId, input.id);
    return `Restored "${titleOf(note)}". Version: ${note.version}.`;
  },
});

export const listReminders = defineTool({
  name: 'list_reminders',
  title: 'List reminders',
  description:
    "List the person's reminders, soonest first. Times are in their local time. Use organize_note to set or remove one.",
  input: {},
  writes: false,
  async run(_input, context) {
    const reminders = await context.notes.listReminders(context.userId);
    if (reminders.length === 0) return 'There are no reminders.';
    return reminders
      .map(
        (reminder) =>
          `- ${reminder.remindAt}${reminder.recurrence === 'none' ? '' : `, repeats ${reminder.recurrence}`}: ${titleOf(reminder)} (id: ${reminder.noteId})`,
      )
      .join('\n');
  },
});
