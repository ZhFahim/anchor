import type { QuillDelta, QuillInstance, QuillOp } from "./quill";

export const LIST_FORMATS = {
  ORDERED: "ordered",
  BULLET: "bullet",
  CHECKED: "checked",
  UNCHECKED: "unchecked",
} as const;

/**
 * Represents a single line in the editor (content ops + trailing newline op).
 */
export type DeltaLine = {
  contentOps: QuillOp[];
  newlineOp: QuillOp;
};

export function deltaToLines(ops: QuillOp[]): DeltaLine[] {
  const lines: DeltaLine[] = [];
  let currentContentOps: QuillOp[] = [];

  for (const op of ops) {
    if (typeof op.insert === "string" && op.insert.includes("\n")) {
      const parts = op.insert.split("\n");
      for (let i = 0; i < parts.length; i++) {
        const part = parts[i];
        if (part) {
          currentContentOps.push({
            insert: part,
            ...(op.attributes ? { attributes: op.attributes } : {}),
          });
        }
        if (i < parts.length - 1) {
          lines.push({
            contentOps: currentContentOps,
            newlineOp: {
              insert: "\n",
              ...(op.attributes ? { attributes: op.attributes } : {}),
            },
          });
          currentContentOps = [];
        }
      }
    } else {
      currentContentOps.push(op);
    }
  }

  // Only a malformed delta ends without a newline.
  if (currentContentOps.length > 0) {
    lines.push({
      contentOps: currentContentOps,
      newlineOp: { insert: "\n" },
    });
  }

  return lines;
}

/**
 * Plain text of a line (content ops only, no newline).
 */
export function getLineText(line: DeltaLine): string {
  return line.contentOps
    .map((op) => (typeof op.insert === "string" ? op.insert : ""))
    .join("");
}

export function isChecklistLine(line: DeltaLine): boolean {
  const list = line.newlineOp.attributes?.list;
  return list === "checked" || list === "unchecked";
}

export function isCheckedLine(line: DeltaLine): boolean {
  return line.newlineOp.attributes?.list === "checked";
}

/**
 * Nesting level of a line (0 = top level).
 */
export function indentOf(line: DeltaLine): number {
  const value = line.newlineOp.attributes?.indent;
  return typeof value === "number" ? value : 0;
}

/**
 * Last line of the block headed by [index]: the line plus the contiguous
 * run of following lines (up to [rangeEnd]) with deeper indent.
 */
export function blockEndIndex(
  lines: DeltaLine[],
  index: number,
  rangeEnd: number,
): number {
  const base = indentOf(lines[index]);
  let end = index;
  while (end < rangeEnd && indentOf(lines[end + 1]) > base) {
    end++;
  }
  return end;
}

export function getLineLength(line: DeltaLine): number {
  let len = 0;
  for (const op of line.contentOps) {
    if (typeof op.insert === "string") {
      len += op.insert.length;
    } else if (op.insert !== undefined) {
      len += 1; // Embeds count as 1 character
    }
  }
  return len + 1; // +1 for the newline
}

export function getLineStartPosition(
  lines: DeltaLine[],
  lineIndex: number,
): number {
  let pos = 0;
  for (let i = 0; i < lineIndex; i++) {
    pos += getLineLength(lines[i]);
  }
  return pos;
}

export function findLineIndexAtPosition(
  lines: DeltaLine[],
  position: number,
): number {
  let pos = 0;
  for (let i = 0; i < lines.length; i++) {
    const lineLen = getLineLength(lines[i]);
    if (position < pos + lineLen) {
      return i;
    }
    pos += lineLen;
  }
  return lines.length - 1;
}

/** [formatOf] returns null to leave a line as it is. */
export function lineFormatOps(
  lines: DeltaLine[],
  formatOf: (
    line: DeltaLine,
    index: number,
    start: number,
  ) => QuillOp["attributes"] | null,
): QuillOp[] {
  const ops: QuillOp[] = [];
  let cursor = 0;
  let position = 0;
  lines.forEach((line, index) => {
    const newline = position + getLineLength(line) - 1;
    const attributes = formatOf(line, index, position);
    position = newline + 1;
    if (!attributes) return;
    if (newline > cursor) ops.push({ retain: newline - cursor });
    ops.push({ retain: 1, attributes });
    cursor = newline + 1;
  });
  return ops;
}

export const MAX_LIST_INDENT = 3;

export const LINE_FORMATS = [
  "header",
  "list",
  "blockquote",
  "indent",
  "code-block",
];

/**
 * Delta that indents (direction 1) or outdents (direction -1) the list lines
 * intersecting the selection [index, index+length], except those `isLeftOut`
 * names. Indenting is clamped to MAX_LIST_INDENT and to one level deeper than
 * the line above, which must be a list line itself. Null when nothing changes.
 */
export function buildListIndentDelta(
  currentDelta: { ops: QuillOp[] },
  index: number,
  length: number,
  direction: 1 | -1,
  isLeftOut: (line: number) => boolean = () => false,
): { ops: QuillOp[] } | null {
  const lines = deltaToLines(currentDelta.ops);
  const selEnd = length > 0 ? index + length : index + 1;
  const effective: number[] = [];

  const ops = lineFormatOps(lines, (line, i, start) => {
    const newlineOffset = start + getLineLength(line) - 1;
    const inRange = start < selEnd && index <= newlineOffset;
    const isList = line.newlineOp.attributes?.list !== undefined;
    let newIndent = indentOf(line);

    if (inRange && isList && !isLeftOut(i)) {
      if (direction === 1) {
        const prevIsList =
          i > 0 && lines[i - 1].newlineOp.attributes?.list !== undefined;
        let cap = prevIsList ? effective[i - 1] + 1 : 0;
        if (cap > MAX_LIST_INDENT) cap = MAX_LIST_INDENT;
        const proposed = newIndent + 1;
        if (proposed <= cap) newIndent = proposed;
      } else if (newIndent > 0) {
        newIndent -= 1;
      }
    }
    effective.push(newIndent);

    return newIndent === indentOf(line)
      ? null
      : { indent: newIndent === 0 ? null : newIndent };
  });

  return ops.length ? { ops } : null;
}

export const isFoldedAway = (line: Element) =>
  line.getBoundingClientRect().height === 0;

/** Quill's getText leaves embeds out. */
export function textWithEmbeds(
  quill: QuillInstance,
  index: number,
  length: number,
): string {
  return quill
    .getContents(index, length)
    .ops.map((op) => (typeof op.insert === "string" ? op.insert : "\uFFFC"))
    .join("");
}

/** The one text `change` puts in, when the caret is right after it. */
export function insertedBeforeCaret(
  quill: QuillInstance,
  change: QuillDelta,
): { from: number; text: string } | null {
  let at = 0;
  let inserted: { from: number; text: string } | null = null;
  for (const op of change.ops) {
    if (typeof op.retain === "number") at += op.retain;
    else if (op.insert !== undefined) {
      if (inserted || typeof op.insert !== "string") return null;
      inserted = { from: at, text: op.insert };
      at += op.insert.length;
    }
  }
  const selection = quill.getSelection();
  if (
    !inserted ||
    !selection ||
    selection.length ||
    selection.index !== inserted.from + inserted.text.length
  )
    return null;
  return inserted;
}
