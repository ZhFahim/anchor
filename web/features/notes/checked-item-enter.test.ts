import Delta from "quill-delta";
import { describe, expect, it } from "vitest";
import {
  buildItemBelowSubItemsDelta,
  buildLineBelowCheckedDelta,
  buildOpenItemDelta,
} from "./checked-item-enter";
import type { QuillDelta, QuillOp } from "./quill";
import {
  deltaToLines,
  getLineLength,
  getLineText,
  indentOf,
} from "./quill-lines";

const LISTS = { "[ ]": "unchecked", "[x]": "checked", "- ": "bullet" };

/**
 * One line of a note as "  [x]Eggs": two spaces for each level, then "[ ]",
 * "[x]" or "- " for a list item. "|" is the caret, and "<" to ">" a selection.
 */
const LINE = /^((?: {2})*)(\[[ x]\]|- )?(.*)$/;

function parse(note: string[]) {
  const ops: QuillOp[] = [];
  let text = "";
  for (const line of note) {
    const [, spaces, mark, words] = LINE.exec(line) ?? [];
    text += `${words}\n`;
    const plain = words.replace(/[|<>]/g, "");
    if (plain) ops.push({ insert: plain });
    const list = LISTS[mark as keyof typeof LISTS];
    const indent = spaces.length / 2;
    ops.push({
      insert: "\n",
      ...(list && { attributes: { list, ...(indent && { indent }) } }),
    });
  }
  const index = text.search(/[|<]/);
  const length = text.includes(">") ? text.indexOf(">") - index - 1 : 0;
  return { contents: { ops }, range: { index, length } };
}

function show(contents: QuillDelta, caret: number) {
  let start = 0;
  return deltaToLines(contents.ops).map((line) => {
    const list = line.newlineOp.attributes?.list;
    const mark = Object.entries(LISTS).find(([, value]) => value === list);
    const at = caret - start;
    start += getLineLength(line);
    let words = getLineText(line);
    if (at >= 0 && at < getLineLength(line))
      words = `${words.slice(0, at)}|${words.slice(at)}`;
    return `${"  ".repeat(indentOf(line))}${mark?.[0] ?? ""}${words}`;
  });
}

function enter(note: string[], isSorted: boolean) {
  const { contents, range } = parse(note);
  const opened = buildOpenItemDelta(contents, range, isSorted);
  if (!opened) return null;
  const after = new Delta(contents.ops as never).compose(
    new Delta(opened.delta.ops as never),
  );
  return show({ ops: after.ops as QuillOp[] }, opened.caret);
}

describe("Enter in a checked item", () => {
  const sorted: [string, string[], string[]][] = [
    [
      "at its end",
      ["Shop", "[ ]Milk", "[ ]Tea", "[x]Eggs|", "[x]Bread", "After"],
      ["Shop", "[ ]Milk", "[ ]Tea", "[ ]|", "[x]Eggs", "[x]Bread", "After"],
    ],
    [
      "at its start",
      ["[ ]Milk", "[x]Eggs", "[x]|Bread"],
      ["[ ]Milk", "[ ]|", "[x]Eggs", "[x]Bread"],
    ],
    [
      "between its words",
      ["[ ]Milk", "[x]Eggs", "[x]Rye| bread"],
      ["[ ]Milk", "[ ]| bread", "[x]Eggs", "[x]Rye"],
    ],
    [
      "with every item checked",
      ["Shop", "[x]Milk", "[x]Eggs", "[x]Bread|"],
      ["Shop", "[ ]|", "[x]Milk", "[x]Eggs", "[x]Bread"],
    ],
    ["in a list of one", ["[x]|Milk"], ["[ ]|", "[x]Milk"]],
    [
      "in a sub-item",
      ["[ ]Trip", "  [ ]Bags", "  [x]Shoes|", "  [x]Coat", "[x]Home"],
      ["[ ]Trip", "  [ ]Bags", "  [ ]|", "  [x]Shoes", "  [x]Coat", "[x]Home"],
    ],
    [
      "with sub-items",
      ["[ ]Trip", "  [ ]Bags", "[x]Home|", "  [ ]Plants", "  [x]Keys"],
      ["[ ]Trip", "  [ ]Bags", "[ ]|", "[x]Home", "  [ ]Plants", "  [x]Keys"],
    ],
    [
      "in a checked item's sub-item",
      ["[x]Home", "  [x]Plants", "  [x]Keys|"],
      ["[x]Home", "  [ ]|", "  [x]Plants", "  [x]Keys"],
    ],
    [
      "over open items that end the note",
      ["[x]Milk|", "[ ]Tea", "[x]Eggs", "[ ]Bread"],
      ["[x]Milk", "[ ]Tea", "[x]Eggs", "[ ]Bread", "[ ]|"],
    ],
    [
      "between its words, over an open item",
      ["[x]Oat| milk", "[ ]Tea", "[x]Eggs"],
      ["[x]Oat", "[ ]Tea", "[ ]| milk", "[x]Eggs"],
    ],
    [
      "over an open item with a bullet of its own",
      ["[x]Milk|", "[ ]Tea", "  - Green", "After"],
      ["[x]Milk", "[ ]Tea", "  - Green", "[ ]|", "After"],
    ],
    [
      "next to another list",
      ["[ ]Milk", "Then", "[x]Eggs|", "Last", "[ ]Bread"],
      ["[ ]Milk", "Then", "[ ]|", "[x]Eggs", "Last", "[ ]Bread"],
    ],
    [
      "with some of its words selected",
      ["[ ]Milk", "[x]Rye <dark> bread"],
      ["[ ]Milk", "[ ]| bread", "[x]Rye "],
    ],
    [
      "with its first words selected",
      ["[ ]Milk", "[x]<Rye> bread"],
      ["[ ]Milk", "[ ]|", "[x] bread"],
    ],
  ];
  it.each(sorted)(
    "%s puts an open one after the open ones",
    (_, note, expected) => {
      expect(enter(note, true)).toEqual(expected);
    },
  );

  const inPlace: [string, string[], string[]][] = [
    [
      "at its end",
      ["[ ]Milk", "[x]Eggs|", "[x]Bread"],
      ["[ ]Milk", "[x]Eggs", "[ ]|", "[x]Bread"],
    ],
    ["between its words", ["[x]Rye| bread"], ["[x]Rye", "[ ]| bread"]],
    ["at its start", ["[x]Eggs", "[x]|Bread"], ["[x]Eggs", "[ ]", "[x]|Bread"]],
    [
      "in a sub-item",
      ["[ ]Trip", "  [x]Bags|"],
      ["[ ]Trip", "  [x]Bags", "  [ ]|"],
    ],
    [
      "with some of its words selected",
      ["[x]Rye <dark> bread"],
      ["[x]Rye ", "[ ]| bread"],
    ],
  ];
  it.each(inPlace)(
    "%s opens the item next to it when checked items stay in place",
    (_, note, expected) => {
      expect(enter(note, false)).toEqual(expected);
    },
  );

  it("keeps the formatting of the words it moves", () => {
    const contents = {
      ops: [
        { insert: "Milk" },
        { insert: "\n", attributes: { list: "checked" } },
        { insert: "Rye bread", attributes: { bold: true } },
        { insert: "\n", attributes: { list: "checked" } },
      ],
    };
    const opened = buildOpenItemDelta(contents, { index: 8, length: 0 }, true);
    expect(
      new Delta(contents.ops as never).compose(
        new Delta(opened?.delta.ops as never),
      ).ops,
    ).toEqual([
      { insert: " bread", attributes: { bold: true } },
      { insert: "\n", attributes: { list: "unchecked" } },
      { insert: "Milk" },
      { insert: "\n", attributes: { list: "checked" } },
      { insert: "Rye", attributes: { bold: true } },
      { insert: "\n", attributes: { list: "checked" } },
    ]);
  });

  it.each([
    ["an open item", ["[ ]Milk|", "[x]Eggs"]],
    ["a plain line", ["Milk|", "[x]Eggs"]],
    ["a selection over two items", ["[x]Mi<lk", "[x]Eg>gs"]],
  ])("leaves %s to the editor", (_, note) => {
    expect(enter(note, true)).toBeNull();
  });
});

describe("Enter on an empty item above checked ones", () => {
  function stepOut(note: string[]) {
    const { contents, range } = parse(note);
    const steppedOut = buildLineBelowCheckedDelta(contents, range.index);
    if (!steppedOut) return null;
    const after = new Delta(contents.ops as never).compose(
      new Delta(steppedOut.delta.ops as never),
    );
    return show({ ops: after.ops as QuillOp[] }, steppedOut.caret);
  }

  it.each([
    [
      "at the end of the note",
      ["[ ]Milk", "[ ]|", "[x]Eggs", "[x]Bread"],
      ["[ ]Milk", "[x]Eggs", "[x]Bread", "|"],
    ],
    [
      "before more text",
      ["[ ]|", "[x]Eggs", "After"],
      ["[x]Eggs", "|", "After"],
    ],
    [
      "with sub-items in the checked ones",
      ["[ ]|", "[x]Trip", "  [ ]Bags", "  - Passport", "After"],
      ["[x]Trip", "  [ ]Bags", "  - Passport", "|", "After"],
    ],
    [
      "in sub-items, one level up",
      ["[ ]Trip", "  [ ]|", "  [x]Bags", "[ ]Shop"],
      ["[ ]Trip", "  [x]Bags", "[ ]|", "[ ]Shop"],
    ],
    [
      "in deeper sub-items",
      ["[ ]Trip", "  [ ]Bags", "    [ ]|", "    [x]Socks", "[x]Shop"],
      ["[ ]Trip", "  [ ]Bags", "    [x]Socks", "  [ ]|", "[x]Shop"],
    ],
  ])("steps out below them, %s", (_, note, expected) => {
    expect(stepOut(note)).toEqual(expected);
  });

  it.each([
    ["an open item follows", ["[ ]|", "[x]Eggs", "[ ]Milk"]],
    ["nothing follows", ["[x]Eggs", "[ ]|"]],
    ["the checked item is its own sub-item", ["[ ]|", "  [x]Eggs"]],
    ["the item has words", ["[ ]Milk|", "[x]Eggs"]],
    ["the line is in another list", ["- |", "[x]Eggs"]],
  ])("steps out where it is when %s", (_, note) => {
    expect(stepOut(note)).toBeNull();
  });
});

describe("Enter on an item with its sub-items folded", () => {
  function enterAbove(note: string[]) {
    const { contents, range } = parse(note);
    const opened = buildItemBelowSubItemsDelta(contents, range.index);
    if (!opened) return null;
    const after = new Delta(contents.ops as never).compose(
      new Delta(opened.delta.ops as never),
    );
    return show({ ops: after.ops as QuillOp[] }, opened.caret);
  }

  it.each([
    [
      "before another item",
      ["[ ]Trip|", "  [x]Bags", "    [x]Tag", "[ ]Shop"],
      ["[ ]Trip", "  [x]Bags", "    [x]Tag", "[ ]|", "[ ]Shop"],
    ],
    [
      "at the end of the note",
      ["[ ]Trip", "  [ ]Bags|", "    [x]Tag"],
      ["[ ]Trip", "  [ ]Bags", "    [x]Tag", "  [ ]|"],
    ],
    [
      "in a bullet list",
      ["- Trip|", "  [x]Bags", "After"],
      ["- Trip", "  [x]Bags", "- |", "After"],
    ],
  ])("opens the next one below them, %s", (_, note, expected) => {
    expect(enterAbove(note)).toEqual(expected);
  });

  it.each([
    ["the caret is between its words", ["[ ]Tr|ip", "  [x]Bags"]],
    ["it has no sub-items", ["[ ]Trip|", "[x]Bags"]],
  ])("leaves it to the editor when %s", (_, note) => {
    expect(enterAbove(note)).toBeNull();
  });
});
