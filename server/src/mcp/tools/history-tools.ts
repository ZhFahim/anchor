import { z } from 'zod';
import { bodyMarkdown } from '../note-body';
import { titleOf } from './note-format';
import { defineTool } from './tool';

const VERSIONS_PER_LIST = 30;

const noteId = z.string().min(1).describe('The id of the note.');
const versionId = z
  .string()
  .min(1)
  .describe('The id of the saved version, from list_note_versions.');

const CAUSES: Record<string, string> = {
  edit: 'before an edit',
  restore: 'before an earlier version was restored',
  conflict: 'a copy kept when two edits collided',
};

export const listNoteVersions = defineTool({
  name: 'list_note_versions',
  title: 'List the earlier versions of a note',
  description:
    "List the earlier versions kept in a note's history, newest first. Each is the note as it was before a change. Use get_note_version to read one and restore_note_version to bring one back.",
  input: { id: noteId },
  writes: false,
  async run(input, context) {
    const { revisions } = await context.history.list(context.userId, input.id, {
      limit: VERSIONS_PER_LIST,
    });
    if (revisions.length === 0) return 'This note has no earlier versions.';
    return revisions
      .map((revision) => {
        const when = revision.createdAt.slice(0, 16).replace('T', ' ');
        const by = revision.author ? `, by ${revision.author.name}` : '';
        return `- ${when} UTC: "${titleOf(revision)}" (${CAUSES[revision.cause] ?? revision.cause}${by}; id: ${revision.id})`;
      })
      .join('\n');
  },
});

export const getNoteVersion = defineTool({
  name: 'get_note_version',
  title: 'Read an earlier version of a note',
  description: 'Read the title and text a note had in one earlier version.',
  input: { id: noteId, version_id: versionId },
  writes: false,
  async run(input, context) {
    const revision = await context.history.findOne(
      context.userId,
      input.id,
      input.version_id,
    );
    const body = bodyMarkdown(revision.content);
    return [`Title: ${titleOf(revision)}`, '', body || 'No text.'].join('\n');
  },
});

export const restoreNoteVersion = defineTool({
  name: 'restore_note_version',
  title: 'Restore an earlier version of a note',
  description:
    'Put a note back to an earlier version. The text it has now is kept in the history first, so this can be undone the same way.',
  input: { id: noteId, version_id: versionId },
  writes: true,
  async run(input, context) {
    const note = await context.history.restore(
      context.userId,
      input.id,
      input.version_id,
    );
    return `Restored. "${titleOf(note)}" is now version ${note.version}.`;
  },
});
