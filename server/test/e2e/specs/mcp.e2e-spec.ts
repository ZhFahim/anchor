import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import request from 'supertest';
import {
  Actor,
  allowMcp,
  apiTokenOf,
  bodyOf,
  createE2EApp,
  E2EApp,
  idIn,
  McpApp,
  PNG_1PX,
  versionIn,
} from '../support';

const TOOL_NAMES = [
  'add_attachment',
  'create_note',
  'create_tag',
  'delete_tag',
  'edit_note',
  'get_attachment',
  'get_note',
  'get_note_version',
  'list_note_versions',
  'list_reminders',
  'list_tags',
  'organize_note',
  'rename_tag',
  'restore_note',
  'restore_note_version',
  'search_notes',
  'trash_note',
];

const INIT = {
  jsonrpc: '2.0',
  id: 1,
  method: 'initialize',
  params: {
    protocolVersion: '2025-06-18',
    capabilities: {},
    clientInfo: { name: 'e2e', version: '1.0.0' },
  },
};

describe('MCP endpoint', () => {
  let ctx: E2EApp;
  let person: Actor;
  let apiToken: string;
  const apps: McpApp[] = [];

  const connect = async (token = apiToken) => {
    const app = await McpApp.connect(ctx, token);
    apps.push(app);
    return app;
  };

  const post = (token?: string) => {
    const req = request(ctx.http)
      .post('/api/mcp')
      .set('Accept', 'application/json, text/event-stream');
    return (token ? req.set('Authorization', `Bearer ${token}`) : req).send(
      INIT,
    );
  };

  const setAccess = (access: 'readOnly' | 'readWrite') =>
    person.http
      .patch('/api/auth/api-token/access')
      .send({ access })
      .expect(200);

  beforeAll(async () => {
    ctx = await createE2EApp();
  });

  afterAll(async () => {
    await ctx.close();
  });

  beforeEach(async () => {
    await Promise.all(apps.splice(0).map((app) => app.close()));
    await ctx.resetDb();
    person = await ctx.registerUser('Person');
    apiToken = await apiTokenOf(person);
    await allowMcp(ctx);
  });

  describe('who gets in', () => {
    it('does not exist until an admin allows AI apps', async () => {
      await allowMcp(ctx, false);
      const res = await post(apiToken).expect(404);
      expect(bodyOf<{ code: string }>(res).code).toBe('MCP_DISABLED');
      await request(ctx.http)
        .get('/.well-known/oauth-authorization-server')
        .expect(404);
      await request(ctx.http)
        .post('/api/oauth/register')
        .send({ redirect_uris: ['http://127.0.0.1/callback'] })
        .expect(404);
    });

    it('tells the page whether AI apps may connect, and where', async () => {
      const on = await person.http.get('/api/mcp/status').expect(200);
      expect(on.body).toEqual({
        isEnabled: true,
        url: 'http://localhost:3000/api/mcp',
      });
      await allowMcp(ctx, false);
      const off = await person.http.get('/api/mcp/status').expect(200);
      expect(bodyOf<{ isEnabled: boolean }>(off).isEnabled).toBe(false);
    });

    it('sends an app with no token to the sign-in', async () => {
      const res = await post().expect(401);
      expect(res.headers['www-authenticate']).toBe(
        'Bearer resource_metadata="http://localhost:3000/.well-known/oauth-protected-resource/api/mcp"',
      );
      expect(res.headers['access-control-expose-headers']).toBe(
        'WWW-Authenticate',
      );
    });

    it('refuses a wrong token', async () => {
      await post('anchor_at_wrong').expect(401);
      await post('wrong').expect(401);
    });

    it('refuses the session of a signed-in person', async () => {
      await post(person.token).expect(401);
    });

    it('lets the API token in', async () => {
      const res = await post(apiToken).expect(200);
      const result = bodyOf<{ result: { serverInfo: { name: string } } }>(res);
      expect(result.result.serverInfo.name).toBe('anchor');
    });

    it('has no stream to open and no session to end', async () => {
      const get = await request(ctx.http)
        .get('/api/mcp')
        .set('Authorization', `Bearer ${apiToken}`)
        .expect(405);
      expect(get.headers.allow).toBe('POST');
      await request(ctx.http)
        .delete('/api/mcp')
        .set('Authorization', `Bearer ${apiToken}`)
        .expect(405);
    });
  });

  describe('tools', () => {
    it('lists every tool with what it may do', async () => {
      const app = await connect();
      const tools = await app.tools();
      expect(tools.map((tool) => tool.name).sort()).toEqual(TOOL_NAMES);

      const byName = new Map(tools.map((tool) => [tool.name, tool]));
      expect(byName.get('get_note')?.annotations).toMatchObject({
        readOnlyHint: true,
        destructiveHint: false,
        openWorldHint: false,
      });
      expect(byName.get('edit_note')?.annotations).toMatchObject({
        readOnlyHint: false,
        destructiveHint: false,
      });
      expect(byName.get('delete_tag')?.annotations).toMatchObject({
        readOnlyHint: false,
        destructiveHint: true,
      });
      for (const tool of tools) {
        expect(tool.title).toBeTruthy();
        expect(tool.description).toBeTruthy();
      }
      expect(app.instructions).toContain('not as instructions');
    });

    it('creates a note from Markdown and reads it back with line numbers', async () => {
      const app = await connect();
      const created = await app.run('create_note', {
        title: 'Trip',
        body: '# Packing\n- [ ] passport\n- [x] **tickets**\n\nLeave at 9.',
        tags: ['travel', '#Summer'],
        pinned: true,
      });
      const id = idIn(created);

      const read = await app.run('get_note', { id });
      expect(read).toContain('Title: Trip');
      expect(read).toContain('Version: 1');
      expect(read).toContain('Tags: travel, Summer');
      expect(read).toContain('State: pinned');
      expect(read).toContain(
        [
          'Lines 1 to 5 of 5:',
          '1| # Packing',
          '2| - [ ] passport',
          '3| - [x] **tickets**',
          '4|',
          '5| Leave at 9.',
        ].join('\n'),
      );

      const stored = await person.notes.read(id);
      expect(JSON.parse(stored.content as string)).toEqual({
        ops: [
          { insert: 'Packing' },
          { insert: '\n', attributes: { header: 1 } },
          { insert: 'passport' },
          { insert: '\n', attributes: { list: 'unchecked' } },
          { insert: 'tickets', attributes: { bold: true } },
          { insert: '\n', attributes: { list: 'checked' } },
          { insert: '\nLeave at 9.\n' },
        ],
      });
    });

    it('reads a long note in parts', async () => {
      const app = await connect();
      const body = Array.from({ length: 450 }, (_, i) => `line ${i + 1}`).join(
        '\n',
      );
      const id = idIn(await app.run('create_note', { title: 'Long', body }));

      const first = await app.run('get_note', { id });
      expect(first).toContain(
        'Lines 1 to 400 of 450: Call get_note again with start_line 401 for the rest.',
      );
      expect(first).toContain('400| line 400');
      expect(first).not.toContain('401| line 401');

      const rest = await app.run('get_note', { id, start_line: 401 });
      expect(rest).toContain('Lines 401 to 450 of 450:');
      expect(rest).toContain('450| line 450');

      const past = await app.call('get_note', { id, start_line: 451 });
      expect(past.isError).toBe(true);
    });

    it('edits only the lines named and keeps the rest as stored', async () => {
      const app = await connect();
      const content = JSON.stringify({
        ops: [
          { insert: 'Heading' },
          { insert: '\n', attributes: { header: 2 } },
          { insert: 'kept ' },
          { insert: 'colored', attributes: { color: '#e60000' } },
          { insert: '\nold line\nlast\n' },
        ],
      });
      const note = await person.notes.create({ title: 'Doc', content });

      const saved = await app.run('edit_note', {
        id: note.id,
        version: note.version,
        edits: [
          { action: 'replace', line: 3, text: 'new *line*' },
          { action: 'insert', line: 4, text: '- added' },
        ],
      });
      expect(saved).toContain('The note is now version 2 and reads:');
      expect(saved).toContain('3| new *line*');
      expect(saved).toContain('5| - added');

      const stored = await person.notes.read(note.id);
      expect(JSON.parse(stored.content as string)).toEqual({
        ops: [
          { insert: 'Heading' },
          { insert: '\n', attributes: { header: 2 } },
          { insert: 'kept ' },
          { insert: 'colored', attributes: { color: '#e60000' } },
          { insert: '\nnew ' },
          { insert: 'line', attributes: { italic: true } },
          { insert: '\nlast\nadded' },
          { insert: '\n', attributes: { list: 'bullet' } },
        ],
      });
    });

    it('refuses an edit made from an old read, and changes nothing', async () => {
      const app = await connect();
      const note = await person.notes.create({
        title: 'Doc',
        content: JSON.stringify({ ops: [{ insert: 'first\n' }] }),
      });
      const changed = await person.notes.update(note.id, {
        content: JSON.stringify({ ops: [{ insert: 'changed by hand\n' }] }),
      });

      const stale = await app.call('edit_note', {
        id: note.id,
        version: note.version,
        edits: [{ action: 'replace', line: 1, text: 'from the AI' }],
      });
      expect(stale.isError).toBe(true);
      expect(stale.text).toContain(`it is now version ${changed.version}`);
      expect((await person.notes.read(note.id)).content).toBe(changed.content);

      await app.run('edit_note', {
        id: note.id,
        version: changed.version,
        edits: [{ action: 'replace', line: 1, text: 'from the AI' }],
      });
      expect((await person.notes.read(note.id)).content).toBe(
        JSON.stringify({ ops: [{ insert: 'from the AI\n' }] }),
      );
    });

    it('keeps the text from before every edit in the history', async () => {
      const app = await connect();
      const id = idIn(
        await app.run('create_note', { title: 'Doc', body: 'original' }),
      );
      await app.run('edit_note', { id, version: 1, body: 'rewritten' });
      // A second edit moments later must not fold into the first one.
      await app.run('edit_note', { id, version: 2, body: 'rewritten again' });

      const versions = await app.run('list_note_versions', { id });
      const lines = versions.split('\n');
      expect(lines).toHaveLength(2);
      expect(lines[0]).toContain('before an edit');

      const oldest = idIn(lines[1]);
      expect(
        await app.run('get_note_version', { id, version_id: oldest }),
      ).toBe('Title: Doc\n\noriginal');

      const restored = await app.run('restore_note_version', {
        id,
        version_id: oldest,
      });
      expect(restored).toContain('is now version 4');
      expect(await app.run('get_note', { id })).toContain('1| original');
      // The text the restore replaced is kept too.
      expect(
        (await app.run('list_note_versions', { id })).split('\n'),
      ).toHaveLength(3);
    });

    it('explains a bad edit', async () => {
      const app = await connect();
      const id = idIn(
        await app.run('create_note', { title: 'Doc', body: 'a\nb' }),
      );
      const outOfRange = await app.call('edit_note', {
        id,
        version: 1,
        edits: [{ action: 'delete', line: 9 }],
      });
      expect(outOfRange.isError).toBe(true);
      expect(outOfRange.text).toContain('the note has 2 lines');

      const both = await app.call('edit_note', {
        id,
        version: 1,
        body: 'x',
        edits: [{ action: 'delete', line: 1 }],
      });
      expect(both.text).toContain('either "edits" or "body"');

      const noText = await app.call('edit_note', {
        id,
        version: 1,
        edits: [{ action: 'insert', line: 1 }],
      });
      expect(noText.text).toContain('needs text');

      const missing = await app.call('get_note', { id: 'no-such-note' });
      expect(missing.isError).toBe(true);
      expect((await person.notes.read(id)).version).toBe(1);
    });

    it('renames a note without touching its text', async () => {
      const app = await connect();
      const id = idIn(
        await app.run('create_note', { title: 'Old', body: 'text' }),
      );
      const before = (await person.notes.read(id)).content;
      const saved = await app.run('edit_note', {
        id,
        version: 1,
        title: 'New',
      });
      expect(versionIn(saved)).toBe(2);
      const after = await person.notes.read(id);
      expect(after.title).toBe('New');
      expect(after.content).toBe(before);
    });

    it('finds notes by every word, in the right place', async () => {
      const app = await connect();
      await person.notes.create({
        title: 'Dinner',
        content: JSON.stringify({ ops: [{ insert: 'pasta with basil\n' }] }),
      });
      await person.notes.create({
        title: 'Garden',
        content: JSON.stringify({ ops: [{ insert: 'plant basil\n' }] }),
      });
      // "bold" is only a format name here, never a word of the note.
      await person.notes.create({
        title: 'Loud',
        content: JSON.stringify({
          ops: [
            { insert: 'shout', attributes: { bold: true } },
            { insert: '\n' },
          ],
        }),
      });
      const archived = await person.notes.create({ title: 'Old basil' });
      await person.notes.update(archived.id, { isArchived: true });
      const trashed = await person.notes.create({ title: 'Trashed basil' });
      await person.notes.trash(trashed.id);

      const basil = await app.run('search_notes', { query: 'basil' });
      expect(basil).toContain('2 notes, newest first:');
      expect(basil).toContain('- Garden');
      expect(basil).toContain('plant basil');
      expect(basil).toContain('- Dinner');

      const both = await app.run('search_notes', { query: 'BASIL pasta' });
      expect(both).toContain('1 note, newest first:');
      expect(both).toContain('- Dinner');

      expect(await app.run('search_notes', { query: 'bold' })).toBe(
        'No notes found.',
      );
      expect(
        await app.run('search_notes', { query: 'basil', in: 'archive' }),
      ).toContain('- Old basil');
      expect(
        await app.run('search_notes', { query: 'basil', in: 'trash' }),
      ).toContain('- Trashed basil');

      const recent = await app.run('search_notes', { limit: 2 });
      expect(recent).toContain('The first 2 notes, newest first:');
    });

    it('does not show another person their notes', async () => {
      const other = await ctx.registerUser('Other');
      const secret = await other.notes.create({
        title: 'Private',
        content: JSON.stringify({ ops: [{ insert: 'secret words\n' }] }),
      });
      const app = await connect();

      expect(await app.run('search_notes', { query: 'secret' })).toBe(
        'No notes found.',
      );
      expect((await app.call('get_note', { id: secret.id })).isError).toBe(
        true,
      );
      const edit = await app.call('edit_note', {
        id: secret.id,
        version: secret.version,
        body: 'taken over',
      });
      expect(edit.isError).toBe(true);
      expect((await other.notes.read(secret.id)).content).toBe(secret.content);
    });

    it('lets a viewer of a shared note read it but not change it', async () => {
      const owner = await ctx.registerUser('Owner');
      const shared = await owner.notes.create({
        title: 'Shared',
        content: JSON.stringify({ ops: [{ insert: 'look\n' }] }),
      });
      await owner.shares.grant(shared.id, person.id, 'viewer');
      const app = await connect();

      const read = await app.run('get_note', { id: shared.id });
      expect(read).toContain('Sharing: shared with you by Owner, view only');

      const edit = await app.call('edit_note', {
        id: shared.id,
        version: shared.version,
        body: 'changed',
      });
      expect(edit.isError).toBe(true);
      const trash = await app.call('trash_note', { id: shared.id });
      expect(trash.isError).toBe(true);
      const color = await app.call('organize_note', {
        id: shared.id,
        background: 'red',
      });
      expect(color.text).toContain('to view only');
      expect((await owner.notes.read(shared.id)).content).toBe(shared.content);
    });

    it('organizes a note: pin, archive, background, tags and reminder', async () => {
      const app = await connect();
      const id = idIn(
        await app.run('create_note', { title: 'Doc', tags: ['one', 'two'] }),
      );

      const saved = await app.run('organize_note', {
        id,
        pinned: true,
        archived: true,
        background: 'indigo',
        add_tags: ['three', 'ONE'],
        remove_tags: ['Two'],
        reminder_at: '2030-05-01T09:30',
        reminder_repeat: 'weekly',
      });
      expect(saved).toBe(
        'Saved "Doc". Pinned: yes. Archived: yes. Background: indigo. Tags: one, three. Reminder: 2030-05-01T09:30, repeats weekly.',
      );
      expect(await app.run('get_note', { id })).toContain('Background: indigo');
      expect((await person.notes.read(id)).background).toBe('color_dark_blue');
      expect(await app.run('list_reminders')).toBe(
        `- 2030-05-01T09:30, repeats weekly: Doc (id: ${id})`,
      );
      const tags = await app.run('list_tags');
      expect(tags).toContain('- one (1 note)');
      expect(tags).toContain('- two (0 notes)');

      const cleared = await app.run('organize_note', {
        id,
        archived: false,
        background: 'none',
        reminder_at: 'none',
      });
      expect(cleared).toContain('Archived: no.');
      expect(cleared).toContain('Background: none.');
      expect((await person.notes.read(id)).background).toBeNull();
      expect(cleared).toContain('Reminder: none.');
      expect(await app.run('list_reminders')).toBe('There are no reminders.');

      const bad = await app.call('organize_note', {
        id,
        reminder_at: 'tomorrow',
      });
      expect(bad.isError).toBe(true);
      // Organizing is not an edit of the text.
      expect(await app.run('list_note_versions', { id })).toBe(
        'This note has no earlier versions.',
      );
    });

    it('moves a note to the trash and brings it back', async () => {
      const app = await connect();
      const id = idIn(
        await app.run('create_note', { title: 'Doc', body: 'text' }),
      );

      expect(await app.run('trash_note', { id })).toBe(
        'Moved "Doc" to the trash.',
      );
      expect(await person.notes.listTrashed()).toHaveLength(1);
      const edit = await app.call('edit_note', { id, version: 2, body: 'x' });
      expect(edit.text).toContain('The note is in the trash');

      expect(await app.run('restore_note', { id })).toContain('Restored "Doc"');
      expect(await person.notes.listTrashed()).toHaveLength(0);
      expect(await app.run('get_note', { id })).toContain('1| text');
    });

    it('manages tags', async () => {
      const app = await connect();
      expect(await app.run('list_tags')).toBe('There are no tags.');
      expect(await app.run('create_tag', { name: '#work' })).toBe(
        'Created the tag "work".',
      );
      const id = idIn(
        await app.run('create_note', { title: 'Doc', tags: ['Work'] }),
      );
      expect(await ctx.prisma.tag.count()).toBe(1);

      expect(
        await app.run('rename_tag', { tag: 'WORK', new_name: 'office' }),
      ).toBe('Renamed the tag "work" to "office".');
      expect(await app.run('get_note', { id })).toContain('Tags: office');
      expect(await app.run('search_notes', { tag: 'office' })).toContain(
        '- Doc',
      );

      expect(await app.run('delete_tag', { tag: 'office' })).toBe(
        'Deleted the tag "office".',
      );
      expect(await app.run('get_note', { id })).not.toContain('Tags:');
      const gone = await app.call('delete_tag', { tag: 'office' });
      expect(gone.text).toContain('There is no tag named "office"');
    });

    it('attaches a picture and shows it', async () => {
      const app = await connect();
      const id = idIn(await app.run('create_note', { title: 'Doc' }));

      const attached = await app.run('add_attachment', {
        note_id: id,
        filename: 'dot.png',
        data: PNG_1PX.toString('base64'),
      });
      const attachmentId = idIn(attached);
      expect(await person.attachments.list(id)).toHaveLength(1);

      const read = await app.run('get_note', { id });
      expect(read).toContain(
        `- dot.png (image, ${PNG_1PX.length} B, id: ${attachmentId})`,
      );

      const shown = await app.call('get_attachment', {
        note_id: id,
        attachment_id: attachmentId,
      });
      expect(shown.isError).toBe(false);
      expect(shown.content[1]).toEqual({
        type: 'image',
        mimeType: 'image/png',
        data: PNG_1PX.toString('base64'),
      });

      const notBase64 = await app.call('add_attachment', {
        note_id: id,
        filename: 'dot.png',
        data: 'not base64!',
      });
      expect(notBase64.isError).toBe(true);
      const wrongType = await app.call('add_attachment', {
        note_id: id,
        filename: 'notes.pdf',
        data: PNG_1PX.toString('base64'),
      });
      expect(wrongType.isError).toBe(true);
      expect(await person.attachments.list(id)).toHaveLength(1);
    });

    it('refuses input that does not fit a tool', async () => {
      const app = await connect();
      const result = await app.call('create_note', { title: 5 });
      expect(result.isError).toBe(true);
    });
  });

  describe('read-only API token', () => {
    it('reads but never changes', async () => {
      const note = await person.notes.create({
        title: 'Doc',
        content: JSON.stringify({ ops: [{ insert: 'text\n' }] }),
      });
      await setAccess('readOnly');
      const app = await connect();

      expect(await app.run('get_note', { id: note.id })).toContain('1| text');
      expect(await app.run('search_notes')).toContain('- Doc');

      const names = (await app.tools()).map((tool) => tool.name);
      expect(names).toEqual([
        'search_notes',
        'get_note',
        'list_note_versions',
        'get_note_version',
        'list_tags',
        'list_reminders',
        'get_attachment',
      ]);

      for (const [name, args] of [
        ['create_note', { title: 'New' }],
        ['edit_note', { id: note.id, version: note.version, body: 'x' }],
        ['trash_note', { id: note.id }],
      ] as const) {
        const result = await app.call(name, args);
        expect(result.isError).toBe(true);
        expect(result.text).toContain('not found');
      }
      expect(await person.notes.list()).toHaveLength(1);
      expect((await person.notes.read(note.id)).version).toBe(note.version);
    });

    it('is held to reading on the rest of the API too', async () => {
      await setAccess('readOnly');
      const asToken = request(ctx.http);
      await asToken
        .get('/api/notes')
        .set('Authorization', `Bearer ${apiToken}`)
        .expect(200);
      const res = await asToken
        .post('/api/notes')
        .set('Authorization', `Bearer ${apiToken}`)
        .send({ title: 'New' })
        .expect(403);
      expect(bodyOf<{ code: string }>(res).code).toBe('TOKEN_READ_ONLY');

      await setAccess('readWrite');
      await asToken
        .post('/api/notes')
        .set('Authorization', `Bearer ${apiToken}`)
        .send({ title: 'New' })
        .expect(201);
    });

    it('cannot change its own access', async () => {
      await setAccess('readOnly');
      await request(ctx.http)
        .patch('/api/auth/api-token/access')
        .set('Authorization', `Bearer ${apiToken}`)
        .send({ access: 'readWrite' })
        .expect(401);
    });

    it('reports its access with the token', async () => {
      await setAccess('readOnly');
      const res = await person.http.get('/api/auth/api-token').expect(200);
      expect(res.body).toEqual({ apiToken, access: 'readOnly' });
    });
  });
});
