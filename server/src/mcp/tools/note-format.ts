import type { TransformedNote } from '../../notes/utils/note-transformer.util';
import { bodyText } from '../note-body';
import { ToolError, type ToolContext } from './tool';

const EXCERPT_LENGTH = 160;

export const titleOf = (note: { title: string }): string =>
  note.title.trim() || '(no title)';

export const dayOf = (iso: string): string => iso.slice(0, 10);

export function sizeOf(bytes: number): string {
  if (bytes < 1024) return `${bytes} B`;
  if (bytes < 1024 * 1024) return `${Math.round(bytes / 1024)} KB`;
  return `${(bytes / 1024 / 1024).toFixed(1)} MB`;
}

export function reminderOf(note: TransformedNote): string | null {
  if (!note.reminder) return null;
  const { remindAt, recurrence } = note.reminder;
  return recurrence === 'none'
    ? remindAt
    : `${remindAt}, repeats ${recurrence}`;
}

/** The backgrounds the apps offer, by the name they show, in picker order. */
export const BACKGROUNDS = {
  yellow: 'color_yellow',
  orange: 'color_orange',
  brown: 'color_brown',
  red: 'color_red',
  pink: 'color_pink',
  purple: 'color_purple',
  indigo: 'color_dark_blue',
  blue: 'color_blue',
  teal: 'color_teal',
  green: 'color_green',
  dots: 'pattern_dots',
  grid: 'pattern_grid',
  lines: 'pattern_lines',
  waves: 'pattern_waves',
  groceries: 'pattern_groceries',
  music: 'pattern_music',
  travel: 'pattern_travel',
  code: 'pattern_code',
} as const;

export type BackgroundName = keyof typeof BACKGROUNDS;

export const BACKGROUND_NAMES = Object.keys(BACKGROUNDS) as BackgroundName[];

export function backgroundOf(note: {
  background: string | null;
}): BackgroundName | null {
  return (
    BACKGROUND_NAMES.find((name) => BACKGROUNDS[name] === note.background) ??
    null
  );
}

export function accessOf(note: TransformedNote): string | null {
  if (note.permission === 'owner') return null;
  const by = note.sharedBy ? ` by ${note.sharedBy.name}` : '';
  return `shared with you${by}, ${note.permission === 'editor' ? 'you can edit' : 'view only'}`;
}

/** Tag names by id, for the person's own tags. */
export async function tagNames(
  context: ToolContext,
): Promise<Map<string, string>> {
  const tags = await context.tags.findAll(context.userId);
  return new Map(tags.map((tag) => [tag.id, tag.name]));
}

export const cleanTagName = (name: string): string =>
  name.trim().replace(/^#+/, '').trim();

/** The tag with this name, whatever its capitals. */
export async function findTag(context: ToolContext, name: string) {
  const wanted = cleanTagName(name).toLowerCase();
  const tags = await context.tags.findAll(context.userId);
  const tag = tags.find((candidate) => candidate.name.toLowerCase() === wanted);
  if (!tag) {
    throw new ToolError(
      `There is no tag named "${cleanTagName(name)}". Use list_tags to see the tags.`,
    );
  }
  return tag;
}

/** Ids for tag names, creating the tags that do not exist yet. */
export async function tagIdsFor(
  context: ToolContext,
  names: string[],
): Promise<string[]> {
  const tags = await context.tags.findAll(context.userId);
  const idByName = new Map(tags.map((tag) => [tag.name.toLowerCase(), tag.id]));
  const ids: string[] = [];
  for (const name of [...new Set(names.map(cleanTagName).filter(Boolean))]) {
    let id = idByName.get(name.toLowerCase());
    if (!id) {
      id = (await context.tags.create(context.userId, { name })).id;
      idByName.set(name.toLowerCase(), id);
    }
    ids.push(id);
  }
  return ids;
}

function excerptOf(note: TransformedNote, words: string[]): string {
  const text = bodyText(note.content).replace(/\s+/g, ' ').trim();
  if (!text) return '';
  const lower = text.toLowerCase();
  const hit = words
    .map((word) => lower.indexOf(word.toLowerCase()))
    .filter((index) => index !== -1)
    .sort((a, b) => a - b)[0];
  const start = hit === undefined ? 0 : Math.max(0, hit - 40);
  const excerpt = text.slice(start, start + EXCERPT_LENGTH);
  return `${start > 0 ? '…' : ''}${excerpt}${start + EXCERPT_LENGTH < text.length ? '…' : ''}`;
}

/** One search result: a line of facts, then a little of the text. */
export function noteRow(
  note: TransformedNote,
  names: Map<string, string>,
  words: string[],
): string {
  const tags = note.tagIds.flatMap((id) => names.get(id) ?? []);
  const facts = [
    `id: ${note.id}`,
    note.isPinned ? 'pinned' : null,
    tags.length ? `tags: ${tags.join(', ')}` : null,
    reminderOf(note) ? `reminder: ${reminderOf(note)}` : null,
    accessOf(note),
    `updated ${dayOf(note.updatedAt)}`,
  ].filter(Boolean);
  const excerpt = excerptOf(note, words);
  return `- ${titleOf(note)} (${facts.join('; ')})${excerpt ? `\n  ${excerpt}` : ''}`;
}
