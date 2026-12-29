import {
  parseStoredContent,
  type QuillDelta,
  type QuillOp,
  stringifyDelta,
} from "./quill";

/**
 * Quill can't open a note with an embed it has no blot for. In the editor such
 * an embed is `{ foreign: { key, value } }`.
 */
export const FOREIGN_EMBED_FORMAT = "foreign";

export type ForeignEmbedValue = { key: string; value: unknown };

function embedKeyOf(op: QuillOp): string | null {
  const insert = op.insert;
  if (!insert || typeof insert !== "object") return null;
  return Object.keys(insert)[0] ?? null;
}

export function foreignEmbedOf(op: QuillOp): ForeignEmbedValue | null {
  if (embedKeyOf(op) !== FOREIGN_EMBED_FORMAT) return null;
  const value = (op.insert as Record<string, unknown>)[FOREIGN_EMBED_FORMAT];
  if (!value || typeof value !== "object") return null;
  const { key } = value as ForeignEmbedValue;
  return typeof key === "string"
    ? { key, value: (value as ForeignEmbedValue).value }
    : null;
}

function toEditorEmbeds(ops: QuillOp[]): QuillOp[] {
  return ops.map((op) => {
    const key = embedKeyOf(op);
    if (key === null) return op;
    const value = (op.insert as Record<string, unknown>)[key];
    return { ...op, insert: { [FOREIGN_EMBED_FORMAT]: { key, value } } };
  });
}

function toStoredEmbeds(ops: QuillOp[]): QuillOp[] {
  return ops.map((op) => {
    const foreign = foreignEmbedOf(op);
    return foreign ? { ...op, insert: { [foreign.key]: foreign.value } } : op;
  });
}

export function parseEditorContent(
  content: string | null | undefined,
): QuillDelta {
  return { ops: toEditorEmbeds(parseStoredContent(content).ops) };
}

export function stringifyEditorDelta(delta: unknown): string {
  const ops = (delta as QuillDelta | null)?.ops;
  return stringifyDelta(
    Array.isArray(ops) ? { ops: toStoredEmbeds(ops) } : delta,
  );
}
