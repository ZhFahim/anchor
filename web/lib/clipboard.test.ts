import { describe, expect, it } from "vitest";
import { pastedFiles } from "./clipboard";

const image = new File(["x"], "image.png", { type: "image/png" });

function clipboard(files: File[], data: Record<string, string> = {}) {
  return {
    files,
    getData: (type: string) => data[type] ?? "",
  } as unknown as DataTransfer;
}

describe("pastedFiles", () => {
  it("returns a lone image", () => {
    expect(pastedFiles(clipboard([image]))).toEqual([image]);
  });

  it("returns an image copied in a browser", () => {
    const data = { "text/html": '<img src="https://example.com/cat.png">' };
    expect(pastedFiles(clipboard([image], data))).toEqual([image]);
  });

  it("leaves out the picture of copied text", () => {
    const data = { "text/html": "<p>Hello</p>", "text/plain": "Hello" };
    expect(pastedFiles(clipboard([image], data))).toEqual([]);
  });
});
