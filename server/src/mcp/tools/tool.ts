import type { z } from 'zod';
import type { TokenAccess } from '../../generated/prisma/enums';
import type { NoteAttachmentsService } from '../../notes/services/note-attachments.service';
import type { NoteHistoryService } from '../../notes/services/note-history.service';
import type { NotesService } from '../../notes/services/notes.service';
import type { TagsService } from '../../tags/tags.service';
import type { NoteSearchService } from '../note-search.service';

/** Who an AI app is acting for, and how much it may do. */
export interface McpUser {
  userId: string;
  access: TokenAccess;
}

export interface ToolServices {
  notes: NotesService;
  history: NoteHistoryService;
  attachments: NoteAttachmentsService;
  tags: TagsService;
  search: NoteSearchService;
}

export interface ToolContext extends ToolServices {
  userId: string;
}

export type ToolContent =
  | { type: 'text'; text: string }
  | { type: 'image'; data: string; mimeType: string };

export interface Tool<Shape extends z.ZodRawShape = z.ZodRawShape> {
  name: string;
  title: string;
  description: string;
  input: Shape;
  /** Changes something, so read-only access may not run it. */
  writes: boolean;
  /** Cannot be undone from the app. */
  isDestructive?: boolean;
  run: (
    input: z.infer<z.ZodObject<Shape>>,
    context: ToolContext,
  ) => Promise<string | ToolContent[]>;
}

export const defineTool = <Shape extends z.ZodRawShape>(
  tool: Tool<Shape>,
): Tool<Shape> => tool;

/** A failure the AI app should read and act on, like a stale version. */
export class ToolError extends Error {}
