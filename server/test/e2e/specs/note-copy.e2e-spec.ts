import * as fs from 'fs';
import * as path from 'path';
import { randomUUID } from 'crypto';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from 'vitest';
import { Actor, createE2EApp, E2EApp, entryFor } from '../support';

describe('note copies', () => {
  let ctx: E2EApp;
  let owner: Actor;
  let friend: Actor;

  beforeAll(async () => {
    ctx = await createE2EApp();
  });

  afterAll(async () => {
    await ctx.close();
  });

  beforeEach(async () => {
    await ctx.resetDb();
    owner = await ctx.registerUser('Owner');
    friend = await ctx.registerUser('Friend');
  });

  const fileOf = async (attachmentId: string) => {
    const row = await ctx.prisma.noteAttachment.findUniqueOrThrow({
      where: { id: attachmentId },
    });
    return path.join(
      ctx.storage.attachmentsDir,
      row.noteId,
      row.storedFilename,
    );
  };

  describe('a whole note', () => {
    it('copies the text, background, tags and attachments in order', async () => {
      const tag = await owner.tags.create({ name: 'Plans' });
      const note = await owner.notes.create({
        title: 'Trip ',
        content: '[{"insert":"Pack\\n"}]',
        background: 'color_teal',
        tagIds: [tag.id],
      });
      const second = await owner.attachments.upload(note.id, 'second.png');
      const first = await owner.attachments.upload(note.id, 'first.png');

      const copy = await owner.notes.copy(note.id);

      expect(copy.id).not.toBe(note.id);
      expect(copy).toMatchObject({
        title: 'Trip ',
        content: '[{"insert":"Pack\\n"}]',
        background: 'color_teal',
        tagIds: [tag.id],
        permission: 'owner',
        userId: owner.id,
        attachmentCount: 2,
      });
      const copies = await owner.attachments.list(copy.id);
      expect(copies.map((a) => [a.originalFilename, a.position])).toEqual([
        ['first.png', 0],
        ['second.png', 1],
      ]);
      expect(copies.map((a) => a.id)).not.toContain(first.id);
      expect(copies.map((a) => a.id)).not.toContain(second.id);
    });

    it('leaves the pin, archive, reminder and sharing behind', async () => {
      const note = await owner.notes.create({
        title: 'Weekly',
        isPinned: true,
        isArchived: true,
        reminder: { remindAt: '2026-12-20T09:00', recurrence: 'weekly' },
      });
      await owner.shares.grant(note.id, friend.id, 'editor');

      const copy = await owner.notes.copy(note.id);

      expect(copy).toMatchObject({
        isPinned: false,
        isArchived: false,
        reminder: null,
        shareIds: [],
      });
      expect(await friend.notes.list()).toHaveLength(1);
    });

    it('gives the copy files of its own', async () => {
      const note = await owner.notes.create();
      const picture = await owner.attachments.upload(note.id);
      const copy = await owner.notes.copy(note.id);
      const [copied] = await owner.attachments.list(copy.id);
      const copiedFile = await fileOf(copied.id);

      await owner.attachments.remove(note.id, picture.id);

      expect(fs.existsSync(copiedFile)).toBe(true);
      await owner.http
        .get(`/api/notes/${copy.id}/attachments/${copied.id}`)
        .expect(200);
    });

    it('leaves out an attachment whose file is missing', async () => {
      const note = await owner.notes.create();
      const missing = await owner.attachments.upload(note.id, 'missing.png');
      await owner.attachments.upload(note.id, 'kept.png');
      fs.rmSync(await fileOf(missing.id));

      const copy = await owner.notes.copy(note.id);

      const copies = await owner.attachments.list(copy.id);
      expect(copies.map((a) => a.originalFilename)).toEqual(['kept.png']);
    });

    it('lets someone a note is shared with copy it into their own notes', async () => {
      const ownerTag = await owner.tags.create({ name: 'Owner tag' });
      const friendTag = await friend.tags.create({ name: 'Friend tag' });
      const note = await owner.notes.create({
        title: 'Agenda',
        tagIds: [ownerTag.id],
      });
      await owner.attachments.upload(note.id);
      await owner.shares.grant(note.id, friend.id, 'viewer');
      await friend.notes.update(note.id, { tagIds: [friendTag.id] });

      const copy = await friend.notes.copy(note.id);

      expect(copy).toMatchObject({
        title: 'Agenda',
        permission: 'owner',
        userId: friend.id,
        tagIds: [friendTag.id],
        attachmentCount: 1,
      });
      const [copied] = await friend.attachments.list(copy.id);
      expect(copied.uploadedByUserId).toBe(friend.id);
      expect(await owner.notes.list()).toHaveLength(1);
    });

    it('reaches the user’s other devices', async () => {
      const { cursor } = await owner.sync.drain();
      const note = await owner.notes.create({ title: 'Synced' });
      await owner.attachments.upload(note.id);
      const { cursor: before } = await owner.sync.drain({ cursor });

      const copy = await owner.notes.copy(note.id);

      const { entries } = await owner.sync.drain({ cursor: before });
      expect(entryFor(entries, 'note', copy.id).note).toMatchObject({
        title: 'Synced',
      });
      expect(
        entryFor(entries, 'attachments', copy.id).attachments,
      ).toHaveLength(1);
    });

    it('returns the same copy when the request is repeated', async () => {
      const note = await owner.notes.create();
      await owner.attachments.upload(note.id);
      const id = randomUUID();

      const first = await owner.notes.copy(note.id, { id });
      const again = await owner.notes.copy(note.id, { id });

      expect(again.id).toBe(first.id);
      expect(await owner.notes.list()).toHaveLength(2);
      expect(await owner.attachments.list(id)).toHaveLength(1);
    });

    it('refuses a note in trash and a note the user cannot open', async () => {
      const trashed = await owner.notes.create();
      await owner.notes.trash(trashed.id);
      await owner.http.post(`/api/notes/${trashed.id}/copy`).expect(400);

      const unshared = await owner.notes.create();
      await friend.http.post(`/api/notes/${unshared.id}/copy`).expect(404);
    });
  });

  describe('one attachment', () => {
    it('adds the copy after the note’s other attachments', async () => {
      const source = await owner.notes.create();
      const picture = await owner.attachments.upload(source.id, 'from.png');
      const target = await owner.notes.create();
      await owner.attachments.upload(target.id, 'already.png');

      const copied = await owner.attachments.copy(target.id, {
        attachmentId: picture.id,
      });

      expect(copied).toMatchObject({
        noteId: target.id,
        originalFilename: 'from.png',
        position: 1,
        uploadedByUserId: owner.id,
      });
      expect(await fileOf(copied.id)).not.toBe(await fileOf(picture.id));
    });

    it('returns the same copy when the request is repeated', async () => {
      const note = await owner.notes.create();
      const picture = await owner.attachments.upload(note.id);
      const target = await owner.notes.create();
      const id = randomUUID();

      const first = await owner.attachments.copy(target.id, {
        attachmentId: picture.id,
        id,
      });
      const again = await owner.attachments.copy(target.id, {
        attachmentId: picture.id,
        id,
      });

      expect(again.id).toBe(first.id);
      expect(await owner.attachments.list(target.id)).toHaveLength(1);
    });

    it('copies from a note shared with the user, not from any note', async () => {
      const note = await owner.notes.create();
      const picture = await owner.attachments.upload(note.id);
      const target = await friend.notes.create();
      const copy = (attachmentId: string) =>
        friend.http
          .post(`/api/notes/${target.id}/attachments/copy`)
          .send({ attachmentId });

      await copy(picture.id).expect(404);
      await owner.shares.grant(note.id, friend.id, 'viewer');
      await copy(picture.id).expect(201);
    });

    it('answers not found once the original is gone', async () => {
      const note = await owner.notes.create();
      const picture = await owner.attachments.upload(note.id);
      const target = await owner.notes.create();
      await owner.attachments.remove(note.id, picture.id);

      await owner.http
        .post(`/api/notes/${target.id}/attachments/copy`)
        .send({ attachmentId: picture.id })
        .expect(404);
    });
  });
});
