import { describe, expect, it } from "vitest";
import { cardCodeLines, deltaToBlocks, foldTickedItems } from "./note-blocks";

const doc = (ops: unknown[]) => JSON.stringify({ ops });

const line = (text: string, list: string, indent?: number) => [
  { insert: text },
  { insert: "\n", attributes: { list, ...(indent ? { indent } : {}) } },
];

describe("deltaToBlocks", () => {
  it("reads headings, checklists and inline styles", () => {
    const blocks = deltaToBlocks(
      doc([
        { insert: "Plan" },
        { insert: "\n", attributes: { header: 1 } },
        { insert: "Book " },
        { insert: "flights", attributes: { bold: true, highlight: "yellow" } },
        { insert: "\n", attributes: { list: "checked" } },
        { insert: "Pack" },
        { insert: "\n", attributes: { list: "unchecked", indent: 1 } },
      ]),
    );
    expect(blocks.map((b) => b.type)).toEqual(["h1", "check", "check"]);
    expect(blocks[1]).toMatchObject({ done: true, level: 0 });
    expect(blocks[1].runs[1]).toMatchObject({
      text: "flights",
      bold: true,
      highlight: "yellow",
    });
    expect(blocks[2]).toMatchObject({ done: false, level: 1 });
  });

  it("numbers ordered items by level, continuing after a nested run", () => {
    const blocks = deltaToBlocks(
      doc([
        ...line("One", "ordered"),
        ...line("Sub", "ordered", 1),
        ...line("Sub two", "ordered", 1),
        ...line("Two", "ordered"),
      ]),
    );
    expect(blocks.map((b) => b.marker)).toEqual(["1.", "a.", "b.", "2."]);
  });

  it("starts numbered sub-items over under every item", () => {
    const blocks = deltaToBlocks(
      doc([
        ...line("Monday", "bullet"),
        ...line("Call", "ordered", 1),
        ...line("Email", "ordered", 1),
        ...line("Tuesday", "unchecked"),
        ...line("Shop", "ordered", 1),
      ]),
    );
    expect(blocks.flatMap((b) => b.marker ?? [])).toEqual(["a.", "b.", "a."]);
  });

  it("goes on past a quote or code between numbered items", () => {
    const blocks = deltaToBlocks(
      doc([
        ...line("Install", "ordered"),
        ...line("Open a shell", "ordered", 1),
        { insert: "npm install" },
        { insert: "\n", attributes: { "code-block": "plain" } },
        ...line("Check the version", "ordered", 1),
        { insert: "It takes a minute" },
        { insert: "\n", attributes: { blockquote: true } },
        ...line("Start", "ordered"),
        { insert: "\n" },
        ...line("Milk", "ordered"),
      ]),
    );
    expect(blocks.map((b) => b.marker)).toEqual([
      "1.",
      "a.",
      undefined,
      "b.",
      undefined,
      "2.",
      undefined,
      "1.",
    ]);
  });

  it("joins code lines into one block", () => {
    const blocks = deltaToBlocks(
      doc([
        { insert: "a" },
        { insert: "\n", attributes: { "code-block": "plain" } },
        { insert: "b" },
        { insert: "\n", attributes: { "code-block": "plain" } },
      ]),
    );
    expect(blocks).toHaveLength(1);
    expect(blocks[0].runs.map((r) => r.text).join("")).toBe("a\nb");
  });
});

describe("foldTickedItems", () => {
  const line = (text: string, attributes?: Record<string, unknown>) => [
    { insert: text },
    attributes ? { insert: "\n", attributes } : { insert: "\n" },
  ];
  const open = (text: string, indent = 0) =>
    line(text, { list: "unchecked", ...(indent ? { indent } : {}) });
  const ticked = (text: string, indent = 0) =>
    line(text, { list: "checked", ...(indent ? { indent } : {}) });
  const fold = (...lines: unknown[][]) =>
    foldTickedItems(deltaToBlocks(doc(lines.flat()))).map((row) =>
      row.type === "done"
        ? `${row.isAll ? "all " : ""}${row.count} done`
        : row.runs.map((run) => run.text).join(""),
    );

  it("puts the line after the open items of the same list", () => {
    expect(fold(open("Milk"), ticked("Bread"), open("Eggs"))).toEqual([
      "Milk",
      "Eggs",
      "1 done",
    ]);
  });

  it("keeps a fully ticked list's line after the text above it", () => {
    expect(fold(line("Moved in"), ticked("Bank"), ticked("Post"))).toEqual([
      "Moved in",
      "all 2 done",
    ]);
  });

  it("gives each list its own line", () => {
    expect(
      fold(
        line("Before", { header: 2 }),
        ticked("Flights"),
        open("Maps"),
        line("On the day", { header: 2 }),
        open("Pack"),
        ticked("Charge"),
      ),
    ).toEqual(["Before", "Maps", "1 done", "On the day", "Pack", "1 done"]);
  });

  it("counts ticked nested items with their list", () => {
    expect(fold(open("Pack"), ticked("Socks", 1), ticked("Coat", 1))).toEqual([
      "Pack",
      "2 done",
    ]);
  });

  it("adds no line to a list with nothing ticked", () => {
    expect(fold(open("Milk"), line("Later"))).toEqual(["Milk", "Later"]);
  });
});

describe("cardCodeLines", () => {
  it("keeps the first lines of a long block and says it was cut", () => {
    const code = Array.from({ length: 14 }, (_, i) => `line ${i + 1}`).join(
      "\n",
    );
    expect(cardCodeLines(code, 3)).toEqual({
      lines: ["line 1", "line 2", "line 3"],
      isCut: true,
    });
  });

  it("keeps a short block whole", () => {
    expect(cardCodeLines("ls\ncd ..", 3)).toEqual({
      lines: ["ls", "cd .."],
      isCut: false,
    });
  });

  it("leaves out blank lines at the start and end but keeps those inside", () => {
    expect(cardCodeLines("\n  \nif (x) {\n\n}\n\n", 3)).toEqual({
      lines: ["if (x) {", "", "}"],
      isCut: false,
    });
  });

  it("keeps the indent of the first line", () => {
    expect(cardCodeLines("\n    indented", 3).lines).toEqual(["    indented"]);
  });

  it("gives nothing for a blank block", () => {
    expect(cardCodeLines(" \n\n", 3)).toEqual({ lines: [], isCut: false });
  });
});
