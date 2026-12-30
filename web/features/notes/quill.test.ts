import { describe, expect, it } from "vitest";
import { fakeQuill } from "./fixtures/fake-quill";
import {
  findTickedLines,
  keepTextStyles,
  keepTextStylesOnEmptyLine,
  orderedPreviewMarker,
  QUILL_MODULES,
  type QuillDelta,
  type QuillOp,
  startTypedBlock,
  undoConversion,
} from "./quill";

describe("orderedPreviewMarker", () => {
  it("cycles number styles by depth like the editor", () => {
    expect(orderedPreviewMarker(2, 0)).toBe("2.");
    expect(orderedPreviewMarker(2, 1)).toBe("b.");
    expect(orderedPreviewMarker(4, 2)).toBe("iv.");
    expect(orderedPreviewMarker(3, 3)).toBe("3.");
  });

  it("goes on with aa after z", () => {
    expect(orderedPreviewMarker(26, 1)).toBe("z.");
    expect(orderedPreviewMarker(27, 1)).toBe("aa.");
    expect(orderedPreviewMarker(53, 1)).toBe("ba.");
  });
});

describe("findTickedLines", () => {
  const doc = (lines: [string, string | null][]): QuillDelta => {
    const ops: QuillOp[] = [];
    for (const [text, list] of lines) {
      if (text) ops.push({ insert: text });
      ops.push(
        list ? { insert: "\n", attributes: { list } } : { insert: "\n" },
      );
    }
    return { ops };
  };
  const before = doc([
    ["Intro", null],
    ["Milk", "unchecked"],
    ["Eggs", "unchecked"],
    ["Done", "checked"],
  ]);

  it("finds a ticked item's newline", () => {
    const change = {
      ops: [{ retain: 10 }, { retain: 1, attributes: { list: "checked" } }],
    };
    expect(findTickedLines(change, before)).toEqual([10]);
  });

  it("finds every item a range ticked", () => {
    const change = {
      ops: [
        { retain: 10 },
        { retain: 1, attributes: { list: "checked" } },
        { retain: 4 },
        { retain: 1, attributes: { list: "checked" } },
      ],
    };
    expect(findTickedLines(change, before)).toEqual([10, 15]);
  });

  it("ignores unticks, new checklist lines and edits", () => {
    const untick = {
      ops: [{ retain: 20 }, { retain: 1, attributes: { list: "unchecked" } }],
    };
    const fromText = {
      ops: [{ retain: 5 }, { retain: 1, attributes: { list: "checked" } }],
    };
    const typed = { ops: [{ retain: 10 }, { insert: "!" }] };
    expect(findTickedLines(untick, before)).toEqual([]);
    expect(findTickedLines(fromText, before)).toEqual([]);
    expect(findTickedLines(typed, before)).toEqual([]);
  });
});

describe("startTypedBlock", () => {
  const typed = (ops: QuillOp[], change: QuillOp[], caret: number) => {
    const fake = fakeQuill(ops, caret);
    startTypedBlock(fake.quill, { ops: change });
    return { ops: fake.ops(), caret: fake.caret() };
  };

  it.each([
    ["- ", { list: "bullet" }],
    ["* ", { list: "bullet" }],
    ["+ ", { list: "bullet" }],
    ["1. ", { list: "ordered" }],
    ["1) ", { list: "ordered" }],
    ["[] ", { list: "unchecked" }],
    ["[ ] ", { list: "unchecked" }],
    ["[x] ", { list: "checked" }],
    ["# ", { header: 1 }],
    ["## ", { header: 2 }],
    ["### ", { header: 3 }],
    ["> ", { blockquote: true }],
    ["``` ", { "code-block": "plain" }],
  ])("turns %j typed as text into a block", (starter, attributes) => {
    const at = 4 + starter.length - 1;
    expect(
      typed(
        [{ insert: `Top\n${starter}\n` }],
        [{ retain: at }, { insert: " " }],
        at + 1,
      ),
    ).toEqual({
      ops: [{ insert: "Top\n" }, { insert: "\n", attributes }],
      caret: 4,
    });
  });

  it("leaves a starter that follows an embed as text", () => {
    const picture = { insert: { foreign: { key: "image", value: "a.png" } } };
    expect(
      typed([picture, { insert: "- \n" }], [{ retain: 2 }, { insert: " " }], 3)
        .ops,
    ).toEqual([picture, { insert: "- \n" }]);
  });

  it("keeps the text after the caret", () => {
    expect(
      typed([{ insert: "- item\n" }], [{ retain: 1 }, { insert: " " }], 2),
    ).toEqual({
      ops: [
        { insert: "item" },
        { insert: "\n", attributes: { list: "bullet" } },
      ],
      caret: 0,
    });
  });

  it("replaces the line's own kind, keeping a list's indent for a list", () => {
    const item = (attributes: Record<string, unknown>) => [
      { insert: "# " },
      { insert: "\n", attributes },
    ];
    expect(
      typed(
        item({ list: "bullet", indent: 1 }),
        [{ retain: 1 }, { insert: " " }],
        2,
      ).ops,
    ).toEqual([{ insert: "\n", attributes: { header: 1 } }]);
    expect(
      typed(
        [
          { insert: "1. " },
          { insert: "\n", attributes: { list: "bullet", indent: 1 } },
        ],
        [{ retain: 2 }, { insert: " " }],
        3,
      ).ops,
    ).toEqual([{ insert: "\n", attributes: { list: "ordered", indent: 1 } }]);
  });

  it("leaves code blocks and quotes alone", () => {
    for (const attributes of [
      { "code-block": "plain" },
      { blockquote: true },
    ]) {
      const ops = [{ insert: "- " }, { insert: "\n", attributes }];
      expect(typed(ops, [{ retain: 1 }, { insert: " " }], 2).ops).toEqual(ops);
    }
  });

  it("leaves a space typed anywhere else alone", () => {
    const ops = [{ insert: "a - \n" }];
    expect(typed(ops, [{ retain: 3 }, { insert: " " }], 4).ops).toEqual(ops);
    const elsewhere = [{ insert: "- \nnext\n" }];
    expect(typed(elsewhere, [{ retain: 1 }, { insert: " " }], 6).ops).toEqual(
      elsewhere,
    );
    const heading = [{ insert: "#### \n" }];
    expect(typed(heading, [{ retain: 4 }, { insert: " " }], 5).ops).toEqual(
      heading,
    );
  });
});

describe("keepTextStyles", () => {
  const kept = (
    ops: QuillOp[],
    format: Record<string, unknown>,
    length = 0,
  ) => {
    const fake = fakeQuill(ops, 0);
    fake.quill.setSelection(0, length);
    keepTextStyles(fake.quill, format);
    return fake.typedFormat();
  };
  const styles = { bold: true, italic: true, underline: true, strike: true };

  it("goes on in bold, italic, underline and strikethrough", () => {
    expect(kept([{ insert: "\n" }], styles)).toEqual(styles);
  });

  it("ends a highlight, inline code, a link and the line's kind", () => {
    const format = {
      highlight: "green",
      code: true,
      link: "https://example.com",
      header: 1,
    };
    expect(kept([{ insert: "\n" }], { ...format, bold: true })).toEqual({
      bold: true,
    });
  });

  it("switches off what the text at the caret has and the format has not", () => {
    const boldLine = [{ insert: "ld", attributes: { bold: true } }];
    expect(kept([...boldLine, { insert: "\n" }], { italic: true })).toEqual({
      bold: false,
      italic: true,
    });
  });

  it("does nothing in a code block or with text selected", () => {
    const code = { insert: "\n", attributes: { "code-block": "plain" } };
    expect(kept([code], styles)).toEqual({});
    expect(kept([{ insert: "word\n" }], styles, 4)).toEqual({});
  });

  it("goes on in bold after a starter typed in bold", () => {
    const starter = { insert: "- ", attributes: { bold: true } };
    const fake = fakeQuill([starter, { insert: "\n" }], 2);
    startTypedBlock(fake.quill, { ops: [{ retain: 1 }, { insert: " " }] });
    expect(fake.typedFormat()).toEqual({ bold: true });
  });
});

describe("keepTextStylesOnEmptyLine", () => {
  const kept = (ops: QuillOp[], caret: number) => {
    const fake = fakeQuill(ops, caret);
    keepTextStylesOnEmptyLine(fake.quill, { bold: true });
    return fake.typedFormat();
  };

  it("goes on in bold only when the line has no text left", () => {
    expect(kept([{ insert: "one\n\ntwo\n" }], 4)).toEqual({ bold: true });
    expect(kept([{ insert: "one\n\ntwo\n" }], 3)).toEqual({});
    expect(kept([{ insert: "one\n\ntwo\n" }], 5)).toEqual({});
  });
});

describe("undoConversion", () => {
  const converted = () => {
    const fake = fakeQuill([{ insert: "> \n" }], 2);
    startTypedBlock(fake.quill, { ops: [{ retain: 1 }, { insert: " " }] });
    return fake;
  };

  it("undoes a starter while the caret stays where it left it", () => {
    const fake = converted();
    expect(undoConversion(fake.quill)).toBe(true);
    expect(fake.undoCount()).toBe(1);
    expect(undoConversion(fake.quill)).toBe(false);
  });

  it("does nothing once the text or selection has changed", () => {
    const fake = converted();
    fake.emitChange();
    expect(undoConversion(fake.quill)).toBe(false);
    const moved = converted();
    moved.quill.setSelection(1, 0);
    expect(undoConversion(moved.quill)).toBe(false);
    expect(fake.undoCount() + moved.undoCount()).toBe(0);
  });
});

describe("Backspace and Delete at a caret", () => {
  const letters = (...points: number[]) => String.fromCodePoint(...points);
  const press = (key: "before" | "after", text: string) => {
    const ops = [{ insert: `ab${text}cd\n` }];
    const caret = key === "before" ? 2 + text.length : 2;
    const fake = fakeQuill(ops, caret);
    const { handler } =
      QUILL_MODULES.keyboard.bindings[`delete character ${key}`];
    const isLeftToBrowser = handler.call(
      { quill: fake.quill },
      { index: caret, length: 0 },
      { format: {}, prefix: "" },
    );
    return isLeftToBrowser ? "browser" : [fake.ops()[0].insert, fake.caret()];
  };

  it.each([
    ["a family", letters(0x1f468, 0x200d, 0x1f469, 0x200d, 0x1f467)],
    ["a flag", letters(0x1f1e7, 0x1f1e9)],
    ["a skin tone", letters(0x1f44d, 0x1f3fd)],
    ["a keycap", letters(0x31, 0xfe0f, 0x20e3)],
  ])("deletes a whole emoji: %s", (_, emoji) => {
    expect(press("before", emoji)).toEqual(["abcd\n", 2]);
    expect(press("after", emoji)).toEqual(["abcd\n", 2]);
  });

  it.each([
    ["Bengali", letters(0x995, 0x9cd, 0x9b7, 0x9bf)],
    ["Hindi", letters(0x915, 0x93f)],
    ["Thai", letters(0xe01, 0xe35, 0xe48)],
    ["an accent", letters(0x65, 0x301)],
  ])("Backspace takes other letters apart, Delete doesn't: %s", (_, text) => {
    expect(press("before", text)).toBe("browser");
    expect(press("after", text)).toEqual(["abcd\n", 2]);
  });

  it("leaves plain letters to the browser", () => {
    expect(press("before", "1")).toBe("browser");
    expect(press("after", "1")).toBe("browser");
  });
});
