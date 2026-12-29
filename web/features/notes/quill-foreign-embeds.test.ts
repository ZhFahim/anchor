import { describe, expect, it } from "vitest";
import {
  foreignEmbedOf,
  parseEditorContent,
  stringifyEditorDelta,
} from "./quill-foreign-embeds";

const stored = JSON.stringify({
  ops: [
    { insert: "Before " },
    { insert: { image: "https://example.com/cat.png" } },
    {
      insert: { video: "https://example.com/clip" },
      attributes: { bold: true },
    },
    { insert: " after\n" },
  ],
});

describe("parseEditorContent", () => {
  it("wraps every embed and leaves text alone", () => {
    expect(parseEditorContent(stored).ops).toEqual([
      { insert: "Before " },
      {
        insert: {
          foreign: { key: "image", value: "https://example.com/cat.png" },
        },
      },
      {
        insert: {
          foreign: { key: "video", value: "https://example.com/clip" },
        },
        attributes: { bold: true },
      },
      { insert: " after\n" },
    ]);
  });

  it("gives an empty note for no content", () => {
    expect(parseEditorContent(null).ops).toEqual([{ insert: "\n" }]);
  });
});

describe("stringifyEditorDelta", () => {
  it("saves an opened note back as it was stored", () => {
    expect(stringifyEditorDelta(parseEditorContent(stored))).toBe(stored);
  });

  it("keeps an embed that was stored under the wrapper's own key", () => {
    const odd = JSON.stringify({
      ops: [
        { insert: { foreign: { key: "image", value: "x" } } },
        { insert: "\n" },
      ],
    });
    expect(stringifyEditorDelta(parseEditorContent(odd))).toBe(odd);
  });

  it("saves an empty note for anything that is not a delta", () => {
    expect(stringifyEditorDelta(null)).toBe('{"ops":[{"insert":"\\n"}]}');
  });
});

describe("foreignEmbedOf", () => {
  it("reads a wrapped embed and nothing else", () => {
    expect(
      foreignEmbedOf({ insert: { foreign: { key: "image", value: 1 } } }),
    ).toEqual({ key: "image", value: 1 });
    expect(foreignEmbedOf({ insert: "text" })).toBeNull();
    expect(foreignEmbedOf({ insert: { foreign: "broken" } })).toBeNull();
  });
});
