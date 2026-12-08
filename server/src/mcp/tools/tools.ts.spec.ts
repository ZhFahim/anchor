import { beforeEach, describe, it, expect, vi } from 'vitest';

import {
  noteSearch,
  noteGet,
  noteEdit,
  noteCreate,
  listNotes,
  noteReminders,
  noteAttachments,
  tools,
} from './tools';
import type { McpUserContext, McpServices } from './tools';

const user: McpUserContext = {
  userId: 'u1',
  authMethod: 'apiToken',
  scope: 'readWrite',
};

const searchNotes = vi.fn().mockResolvedValue([
  {
    id: 'n1',
    title: 'Groceries',
    isArchived: false,
    state: 'active',
    updatedAt: '2026-01-01',
  },
]);
const getNote = vi.fn().mockResolvedValue({
  id: 'n1',
  title: 'Groceries',
  content: 'milk',
  state: 'active',
  isArchived: false,
  version: 3,
  updatedAt: '2026-01-01',
});
const updateNote = vi
  .fn()
  .mockResolvedValue({ id: 'n1', title: 'Groceries v2' });
const listHistory = vi.fn().mockResolvedValue({ revisions: [] });
const findRevision = vi.fn().mockResolvedValue({ id: 'r1', content: 'milk' });
const restoreRevision = vi
  .fn()
  .mockResolvedValue({ id: 'n1', title: 'Groceries' });
const listReminders = vi.fn().mockResolvedValue([]);
const listAttachments = vi.fn().mockResolvedValue([]);
const uploadAttachment = vi
  .fn()
  .mockResolvedValue({ id: 'a9', originalFilename: 'pic.png', type: 'image' });
const createNote = vi.fn().mockResolvedValue({ id: 'n9', title: 'Ideas' });
const listTags = vi.fn().mockResolvedValue([
  { id: 't1', name: 'work' },
  { id: 't2', name: 'home' },
]);
const findArchived = vi.fn().mockResolvedValue([]);
const findTrashed = vi.fn().mockResolvedValue([]);

const services = {
  notes: {
    findAll: searchNotes,
    findOne: getNote,
    update: updateNote,
    create: createNote,
    findArchived,
    findTrashed,
    listReminders,
  },
  history: {
    list: listHistory,
    findOne: findRevision,
    restore: restoreRevision,
  },
  attachments: { findAll: listAttachments, upload: uploadAttachment },
  tags: { findAll: listTags },
  baseUrl: 'https://notes.example.com',
} as unknown as McpServices;

describe('mcp tools', () => {
  beforeEach(() => vi.clearAllMocks());

  it('exposes only the registered tools', () => {
    expect(Object.keys(tools).sort()).toEqual([
      'list_notes',
      'note_attachments',
      'note_create',
      'note_edit',
      'note_get',
      'note_history',
      'note_reminders',
      'note_render',
      'note_search',
      'tag_manage',
    ]);
  });

  it('marks the raw-content tool as app-only (hidden from LLM clients)', () => {
    expect(tools.note_render.visibility).toBe('app');
    // The generic read tool must stay default so LLMs can still get summary.
    expect(tools.note_get.visibility).toBeUndefined();
  });

  it('note_render returns the full rendering payload (Quill Delta)', async () => {
    const out = await tools.note_render.run(user, { noteId: 'n1' }, services);
    expect(getNote).toHaveBeenCalledWith('u1', 'n1');
    const sc = out.structuredContent as {
      title: string;
      content: string;
      version?: number;
      tagIds: string[];
    };
    expect(sc.title).toBe('Groceries');
    expect(sc.content).toBe('milk');
    // version lets the embedded viewer detect stale data for live updates.
    expect(sc.version).toBe(3);
  });

  it("note_attachments lists a note's attachments (action=list)", async () => {
    listAttachments.mockResolvedValue([
      {
        id: 'a1',
        noteId: 'n1',
        originalFilename: 'pic.png',
        type: 'image',
        fileSize: 123,
        createdAt: '2026-01-01',
      },
    ]);
    const out = await noteAttachments.run(
      user,
      { noteId: 'n1', action: 'list' },
      services,
    );
    expect(listAttachments).toHaveBeenCalledWith('u1', 'n1');
    const sc = out.structuredContent as {
      attachments: Array<{ filename: string }>;
    };
    expect(sc.attachments[0].filename).toBe('pic.png');
  });

  it('note_attachments action=download returns a URL + curl command (Atlassian style)', async () => {
    const out = await noteAttachments.run(
      user,
      { noteId: 'n1', action: 'download', attachmentId: 'a1' },
      services,
    );
    const sc = out.structuredContent as { url: string; command: string };
    expect(sc.url).toBe(
      'https://notes.example.com/api/notes/n1/attachments/a1',
    );
    expect(sc.command).toContain('curl');
  });

  it('note_attachments action=upload returns a curl command to POST the file out-of-band', async () => {
    const out = await noteAttachments.run(
      user,
      { noteId: 'n1', action: 'upload', filename: '/tmp/x.png' },
      services,
    );
    const sc = out.structuredContent as { url: string; command: string };
    expect(sc.url).toBe('https://notes.example.com/api/notes/n1/attachments');
    expect(sc.command).toContain("-F 'file=@/tmp/x.png'");
  });

  it('note_attachments action=remove requires confirm and calls the removal service', async () => {
    const remove = vi.fn().mockResolvedValue(undefined);
    const svc = {
      ...services,
      attachments: { findAll: listAttachments, remove },
    } as never;

    const refused = await noteAttachments.run(
      user,
      { noteId: 'n1', action: 'remove', attachmentId: 'a1' },
      svc,
    );
    expect(refused.isError).toBe(true);
    expect(remove).not.toHaveBeenCalled();

    const okRes = await noteAttachments.run(
      user,
      { noteId: 'n1', action: 'remove', attachmentId: 'a1', confirm: true },
      svc,
    );
    expect(remove).toHaveBeenCalledWith('u1', 'n1', 'a1');
    expect(okRes.isError).toBeUndefined();
  });

  it("note_reminders lists the user's reminders, filtering trash by default", async () => {
    listReminders.mockResolvedValue([
      {
        noteId: 'n1',
        title: 'Groceries',
        remindAt: '2026-10-01T09:00',
        recurrence: 'daily',
        noteState: 'active',
      },
      {
        noteId: 'n2',
        title: 'Old',
        remindAt: '2026-10-02T09:00',
        recurrence: 'none',
        noteState: 'trashed',
      },
    ]);
    const out = await noteReminders.run(user, {}, services);
    expect(listReminders).toHaveBeenCalledWith('u1');
    const sc = out.structuredContent as {
      reminders: Array<{ noteId: string }>;
    };
    expect(sc.reminders.map((r) => r.noteId)).toEqual(['n1']);

    const all = await noteReminders.run(user, { state: 'all' }, services);
    const scAll = all.structuredContent as {
      reminders: Array<{ noteId: string }>;
    };
    expect(scAll.reminders).toHaveLength(2);
  });

  it('note_reminders action=set writes a reminder via the notes service', async () => {
    const out = await noteReminders.run(
      user,
      {
        action: 'set',
        noteId: 'n1',
        remindAt: '2026-10-05T09:00',
        recurrence: 'daily',
      },
      services,
    );
    expect(updateNote).toHaveBeenCalledWith('u1', 'n1', {
      reminder: { remindAt: '2026-10-05T09:00', recurrence: 'daily' },
    });
    expect(out.isError).toBeUndefined();
  });

  it('note_reminders action=clear removes the reminder', async () => {
    const out = await noteReminders.run(
      user,
      { action: 'clear', noteId: 'n1' },
      services,
    );
    expect(updateNote).toHaveBeenCalledWith('u1', 'n1', { reminder: null });
    expect(out.isError).toBeUndefined();
  });

  it('note_reminders rejects a malformed remindAt', async () => {
    const out = await noteReminders.run(
      user,
      { action: 'set', noteId: 'n1', remindAt: 'soon' },
      services,
    );
    expect(out.isError).toBe(true);
    expect(updateNote).not.toHaveBeenCalled();
  });

  it('note_history view returns a revision content by id', async () => {
    const out = await tools.note_history.run(
      user,
      { noteId: 'n1', action: 'view', revisionId: 'r1' },
      services,
    );
    expect(findRevision).toHaveBeenCalledWith('u1', 'n1', 'r1');
    const sc = out.structuredContent as { revision: { content?: string } };
    expect(sc.revision.content).toBe('milk');
  });

  it('note_history restore requires confirm and restores the note', async () => {
    const refused = await tools.note_history.run(
      user,
      { noteId: 'n1', action: 'restore', revisionId: 'r1' },
      services,
    );
    expect(refused.isError).toBe(true);
    expect(restoreRevision).not.toHaveBeenCalled();

    const ok = await tools.note_history.run(
      user,
      { noteId: 'n1', action: 'restore', revisionId: 'r1', confirm: true },
      services,
    );
    expect(restoreRevision).toHaveBeenCalledWith('u1', 'n1', 'r1');
    expect(ok.isError).toBeUndefined();
  });

  it('list_notes routes to the archived/trashed/active collections', async () => {
    findArchived.mockResolvedValue([{ id: 'a1', title: 'Arc' }]);
    const archived = await listNotes.run(user, { scope: 'archived' }, services);
    expect(findArchived).toHaveBeenCalledWith('u1');
    const archivedSc = archived.structuredContent as {
      notes: Array<{ id: string }>;
    };
    expect(archivedSc.notes[0].id).toBe('a1');

    await listNotes.run(user, { scope: 'trashed' }, services);
    expect(findTrashed).toHaveBeenCalledWith('u1');

    await listNotes.run(user, { scope: 'active' }, services);
    expect(searchNotes).toHaveBeenCalledWith(
      'u1',
      undefined,
      undefined,
      undefined,
    );
  });

  it('list_notes trashed scope returns the trash collection', async () => {
    findTrashed.mockResolvedValue([{ id: 't1', title: 'Old' }]);
    const trashed = await listNotes.run(user, { scope: 'trashed' }, services);
    const trashedSc = trashed.structuredContent as { scope: string };
    expect(trashedSc.scope).toBe('trashed');
    expect(listNotes.inputShape.scope).toContain('trashed');
  });

  it('note_search forwards query and returns structured results', async () => {
    const out = await noteSearch.run(
      user,
      { query: 'groc', limit: 5 },
      services,
    );
    expect(searchNotes).toHaveBeenCalledWith('u1', 'groc', undefined, 5);
    const outAny = out.structuredContent as {
      notes: Array<{ id: string }>;
    };
    expect(outAny.notes[0].id).toBe('n1');
    expect(out.isError).toBeUndefined();
  });

  it('note_get in summary mode omits content', async () => {
    const out = await noteGet.run(user, { noteId: 'n1' }, services);
    expect(getNote).toHaveBeenCalledWith('u1', 'n1');
    expect(out.structuredContent).not.toHaveProperty('content');
  });

  it('note_get in full mode includes content', async () => {
    const out = await noteGet.run(
      user,
      { noteId: 'n1', mode: 'full' },
      services,
    );
    expect((out.structuredContent as { content: string }).content).toBe('milk');
  });

  it('note_edit returns an error for missing noteId', async () => {
    const out = await noteEdit.run(user, { title: 'x' }, services);
    expect(out.isError).toBe(true);
    expect(updateNote).not.toHaveBeenCalled();
  });

  it('note_edit forwards updates to the notes service', async () => {
    const out = await noteEdit.run(
      user,
      { noteId: 'n1', title: 'Groceries v2', baseVersion: 3 },
      services,
    );
    expect(updateNote).toHaveBeenCalledWith('u1', 'n1', {
      title: 'Groceries v2',
      baseVersion: 3,
    });
    expect(out.structuredContent?.title).toBe('Groceries v2');
  });

  it('note_edit rejects malformed full-body content (no silent corrupt)', async () => {
    const out = await noteEdit.run(
      user,
      { noteId: 'n1', content: 'not delta' },
      services,
    );
    expect(out.isError).toBe(true);
    expect(updateNote).not.toHaveBeenCalled();
  });

  it('note_edit applies a targeted edit_op server-side (P2)', async () => {
    getNote.mockResolvedValueOnce({
      id: 'n1',
      title: 'Groceries',
      content: '{"ops":[{"insert":"one\\n"}]}',
      state: 'active',
      isArchived: false,
      version: 1,
      updatedAt: '2026-01-01',
    });
    const out = await noteEdit.run(
      user,
      { noteId: 'n1', edit_op: { op: 'append_line', text: 'two' } },
      services,
    );
    expect(out.isError).toBeUndefined();
    const call = (
      updateNote.mock.calls as unknown as Array<
        [string, string, { content: string }]
      >
    )[0];
    expect(call?.[2]?.content).toContain('two');
  });

  it('note_create builds paragraphs and checklist items from plain text', async () => {
    const out = await noteCreate.run(
      user,
      {
        title: 'Ideas',
        text: 'First line\n\n- [ ] buy milk\n- [x] ship it',
        tags: ['work', 'missing'],
      },
      services,
    );
    expect(createNote).toHaveBeenCalledTimes(1);
    const [calledUser, dto] = createNote.mock.calls[0] as unknown as [
      string,
      { title: string; content: string; tagIds?: string[] },
    ];
    expect(calledUser).toBe('u1');
    expect(dto.title).toBe('Ideas');
    expect(dto.tagIds).toEqual(['t1']);
    expect(JSON.parse(dto.content)).toEqual({
      ops: [
        { insert: 'First line\n' },
        { insert: '\n' },
        { insert: 'buy milk\n', attributes: { list: 'unchecked' } },
        { insert: 'ship it\n', attributes: { list: 'checked' } },
      ],
    });
    const sc = out.structuredContent as { id: string; skippedTags: string[] };
    expect(sc.id).toBe('n9');
    expect(sc.skippedTags).toEqual(['missing']);
  });

  it('note_create makes an empty note from a title alone', async () => {
    await noteCreate.run(user, { title: '' }, services);
    const dto = createNote.mock.calls[0][1] as {
      title: string;
      content: string;
    };
    expect(dto.title).toBe('');
    expect(JSON.parse(dto.content)).toEqual({ ops: [] });
  });

  it('note_create rejects a non-string title or tags that are not strings', async () => {
    const bad1 = await noteCreate.run(user, { title: 42 }, services);
    expect(bad1.isError).toBe(true);
    const bad2 = await noteCreate.run(
      user,
      { title: 'x', tags: ['ok', 7] },
      services,
    );
    expect(bad2.isError).toBe(true);
    expect(createNote).not.toHaveBeenCalled();
  });

  it('note_attachments action=upload with data stores the bytes through the service', async () => {
    const png = Buffer.from(
      '89504e470d0a1a0a0000000d49484452000000010000000108060000001f15c4890000000a49444154789c6300010000050001',
      'hex',
    );
    const out = await noteAttachments.run(
      user,
      {
        noteId: 'n1',
        action: 'upload',
        filename: 'dot.png',
        data: png.toString('base64'),
      },
      services,
    );
    expect(uploadAttachment).toHaveBeenCalledTimes(1);
    const [calledUser, noteId, file] = uploadAttachment.mock
      .calls[0] as unknown as [
      string,
      string,
      { originalname: string; mimetype: string; size: number; buffer: Buffer },
    ];
    expect(calledUser).toBe('u1');
    expect(noteId).toBe('n1');
    expect(file.originalname).toBe('dot.png');
    expect(file.mimetype).toBe('image/png');
    expect(file.size).toBe(png.length);
    expect(file.buffer.equals(png)).toBe(true);
    const sc = out.structuredContent as { id: string; size: number };
    expect(sc.id).toBe('a9');
    expect(sc.size).toBe(png.length);
  });

  it('note_attachments rejects base64 that does not decode to bytes', async () => {
    const out = await noteAttachments.run(
      user,
      {
        noteId: 'n1',
        action: 'upload',
        filename: 'x.png',
        data: 'not!!base64',
      },
      services,
    );
    expect(out.isError).toBe(true);
    expect(uploadAttachment).not.toHaveBeenCalled();
  });
});
