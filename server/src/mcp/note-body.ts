import {
  deltaToLines,
  parseDeltaOps,
  type DeltaLine,
  type QuillOp,
} from '../import-export/markdown/delta-lines';
import { linesToMarkdown } from '../import-export/markdown/delta-to-markdown';
import { markdownToDelta } from '../import-export/markdown/markdown-to-delta';

/**
 * A note's body the way AI apps see it: Markdown, one numbered line per line
 * of the note. Edits name lines by number and are applied to the stored
 * Delta, so the lines an edit leaves alone keep everything they had.
 */

export type LineEdit =
  | { action: 'replace'; line: number; endLine?: number; text: string }
  | { action: 'insert'; afterLine: number; text: string }
  | { action: 'delete'; line: number; endLine?: number };

export class LineEditError extends Error {}

export function bodyLines(content: string | null): DeltaLine[] {
  return deltaToLines(parseDeltaOps(content) ?? []);
}

/** The whole body as plain Markdown, for search and short previews. */
export function bodyMarkdown(content: string | null): string {
  return linesToMarkdown(bodyLines(content))
    .map((line) => line.text)
    .join('\n')
    .trimEnd();
}

/** The body's words with no formatting marks. */
export function bodyText(content: string | null): string {
  return (parseDeltaOps(content) ?? [])
    .map((op) => (typeof op.insert === 'string' ? op.insert : ''))
    .join('');
}

/**
 * Lines `from` to `to` as "12| text". The fences around a code block are not
 * lines of the note, so they carry no number.
 */
export function numberedBody(
  lines: DeltaLine[],
  from = 1,
  to = lines.length,
): string {
  const shown: { number: number; text: string; fence: string | null }[] = [];
  let fence: string | null = null;
  for (const { text, source } of linesToMarkdown(lines)) {
    if (source === null) {
      fence = fence === null ? text : null;
    } else if (source + 1 >= from && source + 1 <= to) {
      shown.push({ number: source + 1, text, fence });
    }
  }

  const width = String(Math.max(to, 1)).length;
  const unnumbered = `${' '.repeat(width)}| `;
  const out: string[] = [];
  shown.forEach((line, index) => {
    if (line.fence && !shown[index - 1]?.fence) {
      out.push(`${unnumbered}${line.fence}`);
    }
    out.push(`${String(line.number).padStart(width)}| ${line.text}`.trimEnd());
    if (line.fence && !shown[index + 1]?.fence) {
      out.push(`${unnumbered}${line.fence}`);
    }
  });
  return out.join('\n');
}

const LIST_INDENT = '    ';

function listIndentOf(line: DeltaLine | undefined): number | null {
  const attrs = line?.newlineOp.attributes;
  if (!attrs || attrs.list === undefined) return null;
  return typeof attrs.indent === 'number' ? attrs.indent : 0;
}

/**
 * Markdown to note lines. When the text goes in right after a list item, it
 * is read as a continuation of that list, so an indented item nests under it.
 */
export function parseLines(text: string, before?: DeltaLine): DeltaLine[] {
  const alone = () => deltaToLines(markdownToDelta(text).ops);
  const depth = listIndentOf(before);
  if (depth === null) return alone();

  const ancestors = Array.from(
    { length: depth + 1 },
    (_, level) => `${LIST_INDENT.repeat(level)}- x`,
  );
  const parsed = deltaToLines(
    markdownToDelta([...ancestors, text].join('\n')).ops,
  );
  const lead = parsed.slice(0, ancestors.length);
  const isIntact =
    parsed.length > ancestors.length &&
    lead.every(
      (line, level) =>
        listIndentOf(line) === level &&
        line.contentOps.length === 1 &&
        line.contentOps[0].insert === 'x',
    );
  return isIntact ? parsed.slice(ancestors.length) : alone();
}

interface Splice {
  start: number;
  deleteCount: number;
  text: string | null;
  order: number;
}

function toSplice(edit: LineEdit, count: number, order: number): Splice {
  const within = (line: number, low: number) => {
    if (!Number.isInteger(line) || line < low || line > count) {
      throw new LineEditError(
        `Line ${line} is out of range: the note has ${count} line${count === 1 ? '' : 's'}.`,
      );
    }
  };
  if (edit.action === 'insert') {
    within(edit.afterLine, 0);
    return { start: edit.afterLine, deleteCount: 0, text: edit.text, order };
  }
  const endLine = edit.endLine ?? edit.line;
  within(edit.line, 1);
  within(endLine, edit.line);
  return {
    start: edit.line - 1,
    deleteCount: endLine - edit.line + 1,
    text: edit.action === 'replace' ? edit.text : null,
    order,
  };
}

/**
 * Applies edits whose line numbers all refer to the note as it was read.
 * They are applied from the bottom up, so one edit never shifts another.
 */
export function applyLineEdits(
  lines: DeltaLine[],
  edits: LineEdit[],
): DeltaLine[] {
  const splices = edits.map((edit, order) =>
    toSplice(edit, lines.length, order),
  );

  const byPosition = [...splices].sort(
    (a, b) => a.start - b.start || a.deleteCount - b.deleteCount,
  );
  for (let i = 1; i < byPosition.length; i++) {
    const previous = byPosition[i - 1];
    if (previous.start + previous.deleteCount > byPosition[i].start) {
      throw new LineEditError(
        'Two edits touch the same line. Combine them into one edit.',
      );
    }
  }

  // Bottom up. At one position the lines being replaced go first, then the
  // inserts in reverse, which leaves them above those lines in the order given.
  const bottomUp = [...splices].sort(
    (a, b) =>
      b.start - a.start || b.deleteCount - a.deleteCount || b.order - a.order,
  );
  const result = [...lines];
  for (const splice of bottomUp) {
    const added =
      splice.text === null
        ? []
        : parseLines(splice.text, lines[splice.start - 1]);
    result.splice(splice.start, splice.deleteCount, ...added);
  }
  return result;
}

const sameAttributes = (a: QuillOp, b: QuillOp): boolean =>
  JSON.stringify(a.attributes ?? null) === JSON.stringify(b.attributes ?? null);

/** Delta JSON for the lines, with neighboring runs of one format joined. */
export function linesToContent(lines: DeltaLine[]): string {
  const ops: QuillOp[] = [];
  const push = (op: QuillOp) => {
    const last = ops[ops.length - 1];
    if (
      last &&
      typeof last.insert === 'string' &&
      typeof op.insert === 'string' &&
      sameAttributes(last, op)
    ) {
      last.insert += op.insert;
    } else {
      ops.push({ ...op });
    }
  };
  for (const line of lines) {
    line.contentOps.forEach(push);
    push(line.newlineOp);
  }
  // A note with no lines is still one empty line to the editor.
  if (ops.length === 0) ops.push({ insert: '\n' });
  return JSON.stringify({ ops });
}

/** Delta JSON for a whole body written in Markdown. */
export function markdownToContent(markdown: string): string {
  return linesToContent(deltaToLines(markdownToDelta(markdown).ops));
}
