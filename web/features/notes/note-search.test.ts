import { describe, expect, it } from "vitest";
import { noteMatchesSearch, type SearchableNote } from "./note-search";

const tagNames = new Map([
  ["t-work", "Work"],
  ["t-trip", "Lisbon trip"],
]);
const tagNameOf = (id: string) => tagNames.get(id);

const note = (
  title: string,
  text: string,
  tagIds: string[] = [],
): SearchableNote => ({
  title,
  content: JSON.stringify({ ops: [{ insert: `${text}\n` }] }),
  tagIds,
});

describe("noteMatchesSearch", () => {
  it("finds words in the title or the text", () => {
    const groceries = note("Groceries", "Milk and bread");

    expect(noteMatchesSearch(groceries, "groc", tagNameOf)).toBe(true);
    expect(noteMatchesSearch(groceries, "bread", tagNameOf)).toBe(true);
    expect(noteMatchesSearch(groceries, "work", tagNameOf)).toBe(false);
  });

  it("finds a note by one of its tag names, with or without #", () => {
    const plan = note("Plan", "Book the hotel", ["t-trip", "t-work"]);

    expect(noteMatchesSearch(plan, "work", tagNameOf)).toBe(true);
    expect(noteMatchesSearch(plan, "#wo", tagNameOf)).toBe(true);
    expect(noteMatchesSearch(plan, "#lisbon trip", tagNameOf)).toBe(true);
    expect(noteMatchesSearch(plan, "on tr", tagNameOf)).toBe(true);
  });

  it("matches # only against tag names", () => {
    const hashInText = note("Plan", "Ask about #work later");
    const tagged = note("Plan", "Nothing here", ["t-work"]);

    expect(noteMatchesSearch(tagged, "#work", tagNameOf)).toBe(true);
    expect(noteMatchesSearch(tagged, "#trip", tagNameOf)).toBe(false);
    // Typed text still matches as text.
    expect(noteMatchesSearch(hashInText, "#work", tagNameOf)).toBe(true);
  });

  it("skips tags it doesn't know and notes without tags", () => {
    expect(
      noteMatchesSearch(note("A", "b", ["t-gone"]), "gone", tagNameOf),
    ).toBe(false);
    expect(
      noteMatchesSearch(
        { title: "A", content: null, tagIds: undefined },
        "a",
        tagNameOf,
      ),
    ).toBe(true);
  });
});
