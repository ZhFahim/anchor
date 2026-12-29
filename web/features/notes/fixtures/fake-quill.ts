import Delta from "quill-delta";
import type { QuillDelta, QuillInstance, QuillOp } from "../quill";

export function fakeQuill(ops: QuillOp[], caret: number) {
  let document = new Delta(ops as never);
  let selection = { index: caret, length: 0 };
  let undoCount = 0;
  const typedFormat: Record<string, unknown> = {};
  const changeHandlers: (() => void)[] = [];
  const quill = {
    getSelection: () => selection,
    setSelection: (index: number, length = 0) => {
      selection = { index, length };
    },
    getContents: (index = 0, length = document.length() - index) =>
      document.slice(index, index + length),
    getText: (index: number, length: number) =>
      document
        .slice(index, index + length)
        .map((op) => (typeof op.insert === "string" ? op.insert : ""))
        .join(""),
    getLine: (index: number) => {
      let found: [unknown, number] = [null, 0];
      let start = 0;
      document.eachLine((line, attributes) => {
        const length = line.length() + 1;
        if (index < start + length) {
          found = [
            { length: () => length, formats: () => attributes },
            index - start,
          ];
          return false;
        }
        start += length;
      });
      return found;
    },
    getFormat: (index: number): Record<string, unknown> => {
      const [, offset] = quill.getLine(index);
      const at = offset ? index - 1 : index;
      const lineBreak = document
        .slice(index)
        .ops.find(({ insert }) => String(insert).includes("\n"));
      return {
        ...document.slice(at, at + 1).ops[0]?.attributes,
        ...lineBreak?.attributes,
      };
    },
    format: (name: string, value: unknown) => {
      typedFormat[name] = value;
    },
    root: new EventTarget(),
    deleteText: (index: number, length: number) => {
      document = document.compose(new Delta().retain(index).delete(length));
    },
    updateContents: (delta: QuillDelta) => {
      document = document.compose(new Delta(delta.ops as never));
    },
    formatText: (
      index: number,
      length: number,
      name: string,
      value: unknown,
    ) => {
      document = document.compose(
        new Delta().retain(index).retain(length, { [name]: value }),
      );
    },
    once: (_event: string, handler: () => void) => {
      changeHandlers.push(handler);
    },
    history: {
      cutoff: () => {},
      stack: { undo: [] as unknown[], redo: [] as unknown[] },
      undo: () => {
        undoCount++;
      },
      undoKeepingSelection: () => {
        undoCount++;
      },
    },
  };
  return {
    quill: quill as unknown as QuillInstance,
    ops: () => document.ops,
    caret: () => selection.index,
    undoCount: () => undoCount,
    typedFormat: () => typedFormat,
    emitChange: () => {
      for (const handler of changeHandlers.splice(0)) handler();
    },
  };
}
