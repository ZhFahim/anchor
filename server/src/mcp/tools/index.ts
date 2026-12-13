import { addAttachment, getAttachment } from './attachment-tools';
import {
  getNoteVersion,
  listNoteVersions,
  restoreNoteVersion,
} from './history-tools';
import {
  createNote,
  editNote,
  getNote,
  listReminders,
  organizeNote,
  restoreNote,
  searchNotes,
  trashNote,
} from './note-tools';
import { createTag, deleteTag, listTags, renameTag } from './tag-tools';
import type { Tool } from './tool';

export const MCP_TOOLS = [
  searchNotes,
  getNote,
  createNote,
  editNote,
  organizeNote,
  trashNote,
  restoreNote,
  listNoteVersions,
  getNoteVersion,
  restoreNoteVersion,
  listTags,
  createTag,
  renameTag,
  deleteTag,
  listReminders,
  getAttachment,
  addAttachment,
] as Tool[];
