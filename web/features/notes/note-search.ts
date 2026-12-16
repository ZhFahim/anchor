import { deltaToFullPlainText } from "./quill";
import type { Note } from "./types";

export type SearchableNote = Pick<Note, "title" | "content" | "tagIds">;

const searchTextByNote = new WeakMap<SearchableNote, string>();

function searchTextOf(note: SearchableNote) {
  let text = searchTextByNote.get(note);
  if (text === undefined) {
    text = `${note.title}\n${deltaToFullPlainText(note.content)}`.toLowerCase();
    searchTextByNote.set(note, text);
  }
  return text;
}

/**
 * True when [term] (already trimmed and lowercase) is in the note's title, its
 * text or one of its tag names, which match as `#name`.
 */
export function noteMatchesSearch(
  note: SearchableNote,
  term: string,
  tagNameOf: (tagId: string) => string | undefined,
) {
  if (searchTextOf(note).includes(term)) return true;
  return (note.tagIds ?? []).some((id) => {
    const name = tagNameOf(id);
    return name !== undefined && `#${name.toLowerCase()}`.includes(term);
  });
}
