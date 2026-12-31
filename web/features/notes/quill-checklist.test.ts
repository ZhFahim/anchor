import Delta from "quill-delta";
import { describe, expect, it } from "vitest";
import type { QuillDelta, QuillOp } from "./quill";
import {
  buildChecklistDropDelta,
  buildDeleteCheckedDelta,
  buildIndentAroundFoldsDelta,
  buildUncheckAllDelta,
  checklistLineIndexFromOrdinal,
  countChecklistItems,
  createChecklistSortDelta,
  getChecklistDragPlan,
} from "./quill-checklist";

function doc(lines: [string, string | null, number?][]): QuillDelta {
  const ops: QuillOp[] = [];
  for (const [text, list, indent] of lines) {
    if (text) ops.push({ insert: text });
    const attributes = {
      ...(list ? { list } : {}),
      ...(indent ? { indent } : {}),
    };
    ops.push({
      insert: "\n",
      ...(Object.keys(attributes).length ? { attributes } : {}),
    });
  }
  return { ops };
}

/** Push ops through quill-delta so equivalent deltas compare equal. */
function normalized(delta: QuillDelta): QuillOp[] {
  const result = new Delta();
  for (const op of delta.ops) {
    result.push(op as never);
  }
  return result.ops as QuillOp[];
}

/** Apply a move delta and compare the full result against expected lines. */
function expectApplied(
  base: QuillDelta,
  move: QuillDelta | null,
  expected: [string, string | null, number?][],
) {
  expect(move).not.toBeNull();
  const result = new Delta(base.ops as never).compose(
    new Delta((move as QuillDelta).ops as never),
  );
  expect(normalized({ ops: result.ops as QuillOp[] })).toEqual(
    normalized(doc(expected)),
  );
}

/** Apply a move delta and read back the resulting lines. */
function applied(
  base: QuillDelta,
  move: QuillDelta | null,
): [string, string | null][] {
  expect(move).not.toBeNull();
  const result = new Delta(base.ops as never).compose(
    new Delta((move as QuillDelta).ops as never),
  );
  const lines: [string, string | null][] = [];
  let current = "";
  for (const op of result.ops) {
    if (typeof op.insert !== "string") {
      current += "⌘"; // embed marker
      continue;
    }
    const parts = op.insert.split("\n");
    for (let i = 0; i < parts.length; i++) {
      current += parts[i];
      if (i < parts.length - 1) {
        const list = (op.attributes as { list?: string } | undefined)?.list;
        lines.push([current, list ?? null]);
        current = "";
      }
    }
  }
  expect(current).toBe(""); // document still ends with a newline
  return lines;
}

const abcd = doc([
  ["a", "unchecked"],
  ["b", "unchecked"],
  ["c", "unchecked"],
  ["d", "unchecked"],
]);

describe("buildChecklistDropDelta", () => {
  it("moves a line down (gap after a later line)", () => {
    expect(applied(abcd, buildChecklistDropDelta(abcd, 0, 3))).toEqual([
      ["b", "unchecked"],
      ["c", "unchecked"],
      ["a", "unchecked"],
      ["d", "unchecked"],
    ]);
  });

  it("moves a line up (gap before an earlier line)", () => {
    expect(applied(abcd, buildChecklistDropDelta(abcd, 3, 1))).toEqual([
      ["a", "unchecked"],
      ["d", "unchecked"],
      ["b", "unchecked"],
      ["c", "unchecked"],
    ]);
  });

  it("moves the first line to the very end of the document", () => {
    expect(applied(abcd, buildChecklistDropDelta(abcd, 0, 4))).toEqual([
      ["b", "unchecked"],
      ["c", "unchecked"],
      ["d", "unchecked"],
      ["a", "unchecked"],
    ]);
  });

  it("moves the last line of the document to the top", () => {
    expect(applied(abcd, buildChecklistDropDelta(abcd, 3, 0))).toEqual([
      ["d", "unchecked"],
      ["a", "unchecked"],
      ["b", "unchecked"],
      ["c", "unchecked"],
    ]);
  });

  it("returns null for a no-op gap (own position or just after)", () => {
    expect(buildChecklistDropDelta(abcd, 1, 1)).toBeNull();
    expect(buildChecklistDropDelta(abcd, 1, 2)).toBeNull();
  });

  it("lines keep their own attributes across a move", () => {
    const mixed = doc([
      ["a", "unchecked"],
      ["b", "checked"],
      ["c", "unchecked"],
    ]);
    expect(applied(mixed, buildChecklistDropDelta(mixed, 0, 3))).toEqual([
      ["b", "checked"],
      ["c", "unchecked"],
      ["a", "unchecked"],
    ]);
  });

  it("inline formatting travels with the moved line", () => {
    const withBold: QuillDelta = {
      ops: [
        { insert: "plain " },
        { insert: "bold", attributes: { bold: true } },
        { insert: "\n", attributes: { list: "unchecked" } },
        { insert: "b" },
        { insert: "\n", attributes: { list: "unchecked" } },
      ],
    };
    const move = buildChecklistDropDelta(withBold, 0, 2);
    const result = new Delta(withBold.ops as never).compose(
      new Delta((move as QuillDelta).ops as never),
    );
    expect(result.ops).toEqual([
      { insert: "b" },
      { insert: "\n", attributes: { list: "unchecked" } },
      { insert: "plain " },
      { insert: "bold", attributes: { bold: true } },
      { insert: "\n", attributes: { list: "unchecked" } },
    ]);
  });

  it("a paragraph outside the group is untouched", () => {
    const withNote = doc([
      ["a", "unchecked"],
      ["b", "unchecked"],
      ["note", null],
    ]);
    expect(applied(withNote, buildChecklistDropDelta(withNote, 0, 2))).toEqual([
      ["b", "unchecked"],
      ["a", "unchecked"],
      ["note", null],
    ]);
  });
});

describe("getChecklistDragPlan", () => {
  it("bounds gaps to the checklist group", () => {
    const mixed = doc([
      ["intro", null],
      ["a", "unchecked"],
      ["b", "unchecked"],
      ["outro", null],
    ]);
    const plan = getChecklistDragPlan(mixed, 1);
    expect(plan).toMatchObject({
      lineIndex: 1,
      groupStart: 1,
      groupEnd: 2,
      gaps: [{ gap: 1 }, { gap: 2 }, { gap: 3 }],
      groupOrdinal: 0,
      text: "a",
      checked: false,
    });
  });

  it("items move freely across the checked boundary", () => {
    const sorted = doc([
      ["a", "unchecked"],
      ["b", "unchecked"],
      ["c", "checked"],
      ["d", "checked"],
    ]);
    expect(getChecklistDragPlan(sorted, 0)).toMatchObject({
      gaps: [{ gap: 0 }, { gap: 1 }, { gap: 2 }, { gap: 3 }, { gap: 4 }],
    });
    expect(getChecklistDragPlan(sorted, 3)).toMatchObject({
      gaps: [{ gap: 0 }, { gap: 1 }, { gap: 2 }, { gap: 3 }, { gap: 4 }],
      checked: true,
    });
  });

  it("returns null when the item is alone in its group", () => {
    const lone = doc([
      ["intro", null],
      ["a", "unchecked"],
      ["outro", null],
    ]);
    expect(getChecklistDragPlan(lone, 1)).toBeNull();
  });

  it("returns null for non-checklist lines", () => {
    const mixed = doc([
      ["intro", null],
      ["a", "unchecked"],
      ["b", "unchecked"],
    ]);
    expect(getChecklistDragPlan(mixed, 0)).toBeNull();
  });

  it("ordinal accounts for earlier checklist groups", () => {
    const twoGroups = doc([
      ["a", "unchecked"],
      ["b", "unchecked"],
      ["gap", null],
      ["c", "unchecked"],
      ["d", "unchecked"],
    ]);
    const plan = getChecklistDragPlan(twoGroups, 3);
    expect(plan).toMatchObject({
      groupStart: 3,
      groupEnd: 4,
      groupOrdinal: 2,
    });
  });
});

describe("nested checklists", () => {
  const nested = doc([
    ["a", "unchecked"],
    ["a1", "unchecked", 1],
    ["a2", "unchecked", 1],
    ["b", "unchecked"],
  ]);

  it("the drag plan's block includes the line's indented children", () => {
    expect(getChecklistDragPlan(nested, 0)).toMatchObject({
      lineIndex: 0,
      blockEnd: 2,
    });
    expect(getChecklistDragPlan(nested, 1)).toMatchObject({
      lineIndex: 1,
      blockEnd: 1,
    });
  });

  it("the block never crosses the checklist group boundary", () => {
    const grouped = doc([
      ["a", "unchecked"],
      ["a1", "unchecked", 1],
      ["b", "unchecked"],
      ["note", null, 1],
    ]);
    expect(getChecklistDragPlan(grouped, 0)).toMatchObject({ blockEnd: 1 });
  });

  it("every gap carries the indent range the block may take there", () => {
    expect(getChecklistDragPlan(nested, 3)).toMatchObject({
      gaps: [
        { gap: 0, minIndent: 0, maxIndent: 0 },
        { gap: 1, minIndent: 0, maxIndent: 1 },
        { gap: 2, minIndent: 0, maxIndent: 2 },
        { gap: 3, minIndent: 0, maxIndent: 2 },
        { gap: 4, minIndent: 0, maxIndent: 2 },
      ],
    });
  });

  it("a parent block skips its own inside gaps", () => {
    // The deepest child caps the range at MAX_LIST_INDENT - 1.
    expect(getChecklistDragPlan(nested, 0)).toMatchObject({
      lineIndex: 0,
      blockEnd: 2,
      indent: 0,
      gaps: [
        { gap: 0, minIndent: 0, maxIndent: 0 },
        { gap: 3, minIndent: 0, maxIndent: 0 },
        { gap: 4, minIndent: 0, maxIndent: 1 },
      ],
    });
  });

  it("a child may move between parents or out to the top level", () => {
    expect(getChecklistDragPlan(nested, 1)).toMatchObject({
      indent: 1,
      gaps: [
        { gap: 0, minIndent: 0, maxIndent: 0 },
        { gap: 1, minIndent: 0, maxIndent: 1 },
        { gap: 2, minIndent: 0, maxIndent: 1 },
        { gap: 3, minIndent: 0, maxIndent: 2 },
        { gap: 4, minIndent: 0, maxIndent: 1 },
      ],
    });
  });

  it("returns null when a parent's block fills the whole group", () => {
    const full = doc([
      ["p", "unchecked"],
      ["c1", "unchecked", 1],
      ["c2", "unchecked", 1],
    ]);
    expect(getChecklistDragPlan(full, 0)).toBeNull();
  });

  describe("with checked items folded", () => {
    const folded = doc([
      ["p", "unchecked"],
      ["p1", "unchecked", 1],
      ["p2", "checked", 1],
      ["p3", "checked", 1],
      ["q", "unchecked"],
      ["x", "checked"],
      ["x1", "checked", 1],
    ]);

    it("a drop keeps folded sub-items with their parent, at its end", () => {
      expect(getChecklistDragPlan(folded, 4, true)?.gaps).toEqual([
        { gap: 0, minIndent: 0, maxIndent: 0 },
        { gap: 1, minIndent: 0, maxIndent: 1 },
        { gap: 2, minIndent: 1, maxIndent: 2 },
        { gap: 4, minIndent: 0, maxIndent: 0 },
        { gap: 5, minIndent: 0, maxIndent: 0 },
      ]);
    });

    it("a sub-item can't leave its parent right above folded ones", () => {
      expect(getChecklistDragPlan(folded, 1, true)?.gaps).toEqual([
        { gap: 0, minIndent: 0, maxIndent: 0 },
        { gap: 1, minIndent: 1, maxIndent: 1 },
        { gap: 2, minIndent: 1, maxIndent: 1 },
        { gap: 4, minIndent: 0, maxIndent: 0 },
        { gap: 5, minIndent: 0, maxIndent: 1 },
      ]);
    });

    it("an item takes no others in below its own folded sub-items", () => {
      const above = doc([
        ["p", "unchecked"],
        ["p1", "unchecked", 1],
        ["q", "unchecked"],
        ["q1", "checked", 1],
      ]);
      expect(getChecklistDragPlan(above, 2, true)?.gaps).toContainEqual({
        gap: 1,
        minIndent: 1,
        maxIndent: 1,
      });
    });

    it("an item drops between two rows and at the end of the list", () => {
      const rows = doc([
        ["a", "unchecked"],
        ["p", "unchecked"],
        ["p1", "checked", 1],
        ["x", "checked"],
      ]);
      expect(getChecklistDragPlan(rows, 0, true)?.gaps).toContainEqual({
        gap: 3,
        minIndent: 0,
        maxIndent: 0,
      });
      const last = doc([
        ["a", "unchecked"],
        ["p", "unchecked"],
        ["p1", "checked", 1],
      ]);
      expect(getChecklistDragPlan(last, 0, true)?.gaps).toContainEqual({
        gap: 3,
        minIndent: 0,
        maxIndent: 0,
      });
    });
  });

  it("a parent drops with its whole subtree", () => {
    expectApplied(nested, buildChecklistDropDelta(nested, 0, 4), [
      ["b", "unchecked"],
      ["a", "unchecked"],
      ["a1", "unchecked", 1],
      ["a2", "unchecked", 1],
    ]);
  });

  it("gaps inside the dragged block are no-ops", () => {
    for (const gap of [0, 1, 2, 3]) {
      expect(buildChecklistDropDelta(nested, 0, gap)).toBeNull();
    }
  });

  it("a child moves alone within its parent", () => {
    expectApplied(nested, buildChecklistDropDelta(nested, 1, 3), [
      ["a", "unchecked"],
      ["a2", "unchecked", 1],
      ["a1", "unchecked", 1],
      ["b", "unchecked"],
    ]);
  });

  it("a drop can re-indent the block to the gap's level", () => {
    expectApplied(nested, buildChecklistDropDelta(nested, 3, 1, 1), [
      ["a", "unchecked"],
      ["b", "unchecked", 1],
      ["a1", "unchecked", 1],
      ["a2", "unchecked", 1],
    ]);
  });

  it("a shallow drop adopts the children below the gap", () => {
    expectApplied(nested, buildChecklistDropDelta(nested, 3, 1, 0), [
      ["a", "unchecked"],
      ["b", "unchecked"],
      ["a1", "unchecked", 1],
      ["a2", "unchecked", 1],
    ]);
  });

  it("an own-boundary drop with a new indent re-indents in place", () => {
    expectApplied(nested, buildChecklistDropDelta(nested, 3, 4, 1), [
      ["a", "unchecked"],
      ["a1", "unchecked", 1],
      ["a2", "unchecked", 1],
      ["b", "unchecked", 1],
    ]);
    expect(buildChecklistDropDelta(nested, 3, 4, 0)).toBeNull();
  });

  it("children shift with the head and keep their relative depth", () => {
    const deep = doc([
      ["p", "unchecked"],
      ["c1", "unchecked", 1],
      ["g1", "unchecked", 2],
      ["c2", "unchecked", 1],
    ]);
    expectApplied(deep, buildChecklistDropDelta(deep, 1, 0, 0), [
      ["c1", "unchecked"],
      ["g1", "unchecked", 1],
      ["p", "unchecked"],
      ["c2", "unchecked", 1],
    ]);
  });

  it("a mid-level child drops with its own deeper subtree", () => {
    const deep = doc([
      ["p", "unchecked"],
      ["c1", "unchecked", 1],
      ["g1", "unchecked", 2],
      ["c2", "unchecked", 1],
    ]);
    expectApplied(deep, buildChecklistDropDelta(deep, 1, 4), [
      ["p", "unchecked"],
      ["c2", "unchecked", 1],
      ["c1", "unchecked", 1],
      ["g1", "unchecked", 2],
    ]);
  });

  it("checking a parent sinks its whole subtree", () => {
    const toggled = doc([
      ["a", "unchecked"],
      ["b", "checked"],
      ["b1", "unchecked", 1],
      ["c", "unchecked"],
    ]);
    // Toggle position = the newline of "b".
    expectApplied(toggled, createChecklistSortDelta("a\nb".length, toggled), [
      ["a", "unchecked"],
      ["c", "unchecked"],
      ["b", "checked"],
      ["b1", "unchecked", 1],
    ]);
  });

  it("checking a child re-sorts only within its parent", () => {
    const toggled = doc([
      ["p", "unchecked"],
      ["c1", "checked", 1],
      ["c2", "unchecked", 1],
      ["q", "unchecked"],
    ]);
    expectApplied(toggled, createChecklistSortDelta("p\nc1".length, toggled), [
      ["p", "unchecked"],
      ["c2", "unchecked", 1],
      ["c1", "checked", 1],
      ["q", "unchecked"],
    ]);
  });

  it("a checked parent with an open child stays above the finished ones", () => {
    const toggled = doc([
      ["p", "checked"],
      ["c1", "unchecked", 1],
      ["a", "unchecked"],
      ["x", "checked"],
      ["y", "checked"],
      ["y1", "checked", 1],
    ]);
    expectApplied(toggled, createChecklistSortDelta("p".length, toggled), [
      ["a", "unchecked"],
      ["p", "checked"],
      ["c1", "unchecked", 1],
      ["x", "checked"],
      ["y", "checked"],
      ["y1", "checked", 1],
    ]);
  });

  it("checking the last open child puts its parent with the finished ones", () => {
    const toggled = doc([
      ["p", "checked"],
      ["c1", "checked", 1],
      ["q", "checked"],
      ["d1", "unchecked", 1],
      ["x", "checked"],
    ]);
    expectApplied(toggled, createChecklistSortDelta("p\nc1".length, toggled), [
      ["q", "checked"],
      ["d1", "unchecked", 1],
      ["p", "checked"],
      ["c1", "checked", 1],
      ["x", "checked"],
    ]);
  });

  it("unchecking a child brings its checked parent above the finished ones", () => {
    const toggled = doc([
      ["a", "unchecked"],
      ["x", "checked"],
      ["p", "checked"],
      ["c1", "checked", 1],
      ["c2", "unchecked", 1],
    ]);
    const position = "a\nx\np\nc1\nc2".length;
    expectApplied(toggled, createChecklistSortDelta(position, toggled), [
      ["a", "unchecked"],
      ["p", "checked"],
      ["c2", "unchecked", 1],
      ["c1", "checked", 1],
      ["x", "checked"],
    ]);
  });

  it("an item above a shallower one keeps its place and its parent", () => {
    const indented = doc([
      ["Food", "bullet"],
      ["Milk", "unchecked", 1],
      ["Eggs", "checked", 1],
      ["Shop", "unchecked"],
    ]);
    const eggs = "Food\nMilk\nEggs".length;
    expect(createChecklistSortDelta(eggs, indented)).toBeNull();
  });

  it("returns null when the nested group is already ordered", () => {
    const sorted = doc([
      ["p", "unchecked"],
      ["c1", "unchecked", 1],
      ["c2", "checked", 1],
      ["q", "checked"],
    ]);
    expect(createChecklistSortDelta("p\nc1\nc2".length, sorted)).toBeNull();
    expect(createChecklistSortDelta("p\nc1\nc2\nq".length, sorted)).toBeNull();
  });
});

describe("indenting with checked items folded", () => {
  type Lines = [string, string | null, number?][];

  function indent(
    lines: Lines,
    direction: 1 | -1,
    first: string,
    last = first,
  ) {
    const text = lines.map(([line]) => `${line}\n`).join("");
    const start = text.indexOf(first);
    return buildIndentAroundFoldsDelta(
      doc(lines),
      start,
      last === first ? 0 : text.indexOf(last) + last.length - start,
      direction,
    );
  }

  const below: Lines = [
    ["Trip", "unchecked"],
    ["Bags", "checked", 1],
    ["Coat", "checked", 1],
    ["Map", "unchecked"],
    ["Home", "unchecked"],
  ];
  const inside: Lines = [
    ["Trip", "unchecked"],
    ["Map", "unchecked", 1],
    ["Bags", "checked", 1],
    ["Coat", "checked", 1],
    ["Home", "unchecked"],
  ];

  it("an item joins the sub-items above the folded ones", () => {
    expectApplied(doc(below), indent(below, 1, "Map"), inside);
  });

  it("an item leaves the sub-items and the folded ones stay", () => {
    expectApplied(doc(inside), indent(inside, -1, "Map"), below);
  });

  it("the caret stays in its item", () => {
    const change = new Delta(indent(below, 1, "Map")?.ops as never);
    const caret = "Trip\nBags\nCoat\nMa".length;
    expect(change.transformPosition(caret)).toBe("Trip\nMa".length);
  });

  it("folded sub-items go along with their item", () => {
    const outer: Lines = [
      ["Trip", "unchecked"],
      ["Bags", "unchecked"],
      ["Tag", "checked", 1],
    ];
    const inner: Lines = [
      ["Trip", "unchecked"],
      ["Bags", "unchecked", 1],
      ["Tag", "checked", 2],
    ];
    expectApplied(doc(outer), indent(outer, 1, "Bags"), inner);
    expectApplied(doc(inner), indent(inner, -1, "Bags"), outer);
  });

  it("folded items go along with an open one an item takes in", () => {
    const lines: Lines = [
      ["Trip", "unchecked"],
      ["Map", "unchecked", 1],
      ["Tent", "unchecked", 1],
      ["Bags", "checked", 1],
    ];
    expectApplied(doc(lines), indent(lines, -1, "Map"), [
      ["Trip", "unchecked"],
      ["Map", "unchecked"],
      ["Tent", "unchecked", 1],
      ["Bags", "checked", 1],
    ]);
  });

  it("several items at once keep their folded sub-items", () => {
    const lines: Lines = [
      ["Trip", "unchecked"],
      ["Bags", "checked", 1],
      ["Home", "unchecked"],
      ["Key", "checked", 1],
      ["Work", "unchecked"],
      ["Mail", "checked", 1],
    ];
    expectApplied(doc(lines), indent(lines, 1, "Home", "Work"), [
      ["Trip", "unchecked"],
      ["Home", "unchecked", 1],
      ["Key", "checked", 2],
      ["Work", "unchecked", 1],
      ["Mail", "checked", 2],
      ["Bags", "checked", 1],
    ]);
    expect(indent(lines, -1, "Trip", "Work")).toBeNull();
  });

  it("an item stays when its folded sub-items would get too deep", () => {
    const lines: Lines = [
      ["a", "unchecked"],
      ["b", "unchecked", 1],
      ["c", "unchecked", 2],
      ["d", "unchecked", 2],
      ["e", "checked", 3],
    ];
    expect(indent(lines, 1, "d")).toBeNull();
  });
});

describe("checklistLineIndexFromOrdinal", () => {
  it("maps DOM item order back to document line indices", () => {
    const twoGroups = doc([
      ["intro", null],
      ["a", "unchecked"],
      ["gap", null],
      ["b", "checked"],
    ]);
    expect(checklistLineIndexFromOrdinal(twoGroups, 0)).toBe(1);
    expect(checklistLineIndexFromOrdinal(twoGroups, 1)).toBe(3);
    expect(checklistLineIndexFromOrdinal(twoGroups, 2)).toBe(-1);
  });
});

describe("createChecklistSortDelta", () => {
  it("moves a checked item below the unchecked items", () => {
    const toggled = doc([
      ["a", "checked"],
      ["b", "unchecked"],
      ["c", "unchecked"],
    ]);
    // Toggle position = the newline of line 0 ("a\n" -> offset 1)
    expect(applied(toggled, createChecklistSortDelta(1, toggled))).toEqual([
      ["b", "unchecked"],
      ["c", "unchecked"],
      ["a", "checked"],
    ]);
  });

  it("moves an unchecked item above the checked items", () => {
    const toggled = doc([
      ["a", "checked"],
      ["b", "unchecked"],
    ]);
    expect(applied(toggled, createChecklistSortDelta(3, toggled))).toEqual([
      ["b", "unchecked"],
      ["a", "checked"],
    ]);
  });

  it("heals a mixed group: one toggle re-sorts everything, stably", () => {
    // "leggy" (line 4) was just checked in a group that was never sorted.
    const mixed = doc([
      ["observing", "unchecked"],
      ["jsjshs", "checked"],
      ["test", "checked"],
      ["pretty", "unchecked"],
      ["leggy", "checked"],
      ["patio", "unchecked"],
    ]);
    // Toggle position = the newline of "leggy" line.
    const togglePosition = "observing\njsjshs\ntest\npretty\nleggy".length;
    expect(
      applied(mixed, createChecklistSortDelta(togglePosition, mixed)),
    ).toEqual([
      ["observing", "unchecked"],
      ["pretty", "unchecked"],
      ["patio", "unchecked"],
      ["jsjshs", "checked"],
      ["test", "checked"],
      ["leggy", "checked"],
    ]);
  });

  it("returns null when the group is already sorted", () => {
    const sorted = doc([
      ["a", "unchecked"],
      ["b", "checked"],
    ]);
    expect(createChecklistSortDelta(1, sorted)).toBeNull();
    expect(createChecklistSortDelta(3, sorted)).toBeNull();
  });

  it("never touches content before the group (cursor safety)", () => {
    const withIntro = doc([
      ["intro paragraph", null],
      ["a", "checked"],
      ["b", "unchecked"],
    ]);
    const sortDelta = createChecklistSortDelta(
      "intro paragraph\na".length,
      withIntro,
    );
    expect(sortDelta).not.toBeNull();
    // First op must retain past the intro untouched.
    const first = (sortDelta as QuillDelta).ops[0];
    expect(first.retain).toBeGreaterThanOrEqual("intro paragraph\n".length);
  });
});

describe("uncheck all and delete checked items", () => {
  function expectEdited(
    base: QuillDelta,
    change: QuillDelta | null,
    expected: [string, string | null, number?][],
  ) {
    expectApplied(base, change, expected);
    const before = new Delta(base.ops as never);
    const delta = new Delta((change as QuillDelta).ops as never);
    const undone = before.compose(delta).compose(delta.invert(before));
    expect(normalized({ ops: undone.ops as QuillOp[] })).toEqual(
      normalized(base),
    );
  }

  it("counts checklist items and the checked ones", () => {
    expect(
      countChecklistItems(
        doc([
          ["a", "checked"],
          ["b", "unchecked"],
          ["c", "bullet"],
          ["d", null],
        ]),
      ),
    ).toEqual({ items: 2, checked: 1 });
  });

  it("does nothing when nothing is checked", () => {
    const base = doc([
      ["a", "unchecked"],
      ["b", null],
    ]);
    expect(buildUncheckAllDelta(base)).toBeNull();
    expect(buildDeleteCheckedDelta(base)).toBeNull();
  });

  it("unchecks every checklist and keeps the nesting", () => {
    const base = doc([
      ["Shop", null],
      ["milk", "checked"],
      ["oat", "checked", 1],
      ["eggs", "unchecked"],
      ["Pack", null],
      ["socks", "checked"],
    ]);
    expectEdited(base, buildUncheckAllDelta(base), [
      ["Shop", null, 0],
      ["milk", "unchecked", 0],
      ["oat", "unchecked", 1],
      ["eggs", "unchecked", 0],
      ["Pack", null, 0],
      ["socks", "unchecked", 0],
    ]);
  });

  it("deletes checked items and keeps the open ones and the text around", () => {
    const base = doc([
      ["Shop", null],
      ["milk", "checked"],
      ["eggs", "unchecked"],
      ["bread", "checked"],
      ["tea", "unchecked"],
      ["Thanks", null],
    ]);
    expectEdited(base, buildDeleteCheckedDelta(base), [
      ["Shop", null, 0],
      ["eggs", "unchecked", 0],
      ["tea", "unchecked", 0],
      ["Thanks", null, 0],
    ]);
  });

  it("deletes checked items that end the note and keeps the last line", () => {
    const base = doc([
      ["eggs", "unchecked"],
      ["large", "unchecked", 1],
      ["milk", "checked"],
      ["bread", "checked"],
    ]);
    expectEdited(base, buildDeleteCheckedDelta(base), [
      ["eggs", "unchecked", 0],
      ["large", "unchecked", 1],
    ]);
  });

  it("keeps one empty item in a note of only checked items", () => {
    const base = doc([
      ["milk", "checked"],
      ["oat", "checked", 1],
    ]);
    expectEdited(base, buildDeleteCheckedDelta(base), [["", "unchecked", 0]]);
  });

  it("moves open sub-items up a level for each deleted item above", () => {
    const base = doc([
      ["trip", "checked"],
      ["bags", "checked", 1],
      ["passport", "unchecked", 2],
      ["tickets", "unchecked", 1],
      ["home", "unchecked"],
      ["plants", "checked", 1],
      ["water", "unchecked", 2],
      ["keys", "unchecked", 1],
    ]);
    expectEdited(base, buildDeleteCheckedDelta(base), [
      ["passport", "unchecked", 0],
      ["tickets", "unchecked", 0],
      ["home", "unchecked", 0],
      ["water", "unchecked", 1],
      ["keys", "unchecked", 1],
    ]);
  });

  it("moves a bullet under a deleted item up with the open ones", () => {
    const base = doc([
      ["cake", "checked"],
      ["flour", "bullet", 1],
      ["jam", "unchecked"],
    ]);
    expectEdited(base, buildDeleteCheckedDelta(base), [
      ["flour", "bullet", 0],
      ["jam", "unchecked", 0],
    ]);
  });

  it("moves the last kept line up when the items under it end the note", () => {
    const base = doc([
      ["trip", "checked"],
      ["passport", "unchecked", 1],
      ["bags", "checked", 1],
    ]);
    expectEdited(base, buildDeleteCheckedDelta(base), [
      ["passport", "unchecked", 0],
    ]);
  });

  it("keeps formatted text and pictures in the open items", () => {
    const base: QuillDelta = {
      ops: [
        { insert: "milk", attributes: { bold: true } },
        { insert: "\n", attributes: { list: "checked" } },
        { insert: { attachment: "a1" } as never },
        { insert: "\n", attributes: { list: "unchecked" } },
      ],
    };
    const change = buildDeleteCheckedDelta(base);
    const after = new Delta(base.ops as never).compose(
      new Delta((change as QuillDelta).ops as never),
    );
    expect(after.ops).toEqual([
      { insert: { attachment: "a1" } },
      { insert: "\n", attributes: { list: "unchecked" } },
    ]);
  });
});
