import Delta from "quill-delta";
import type { QuillDelta, QuillOp } from "./quill";
import {
  blockEndIndex,
  buildListIndentDelta,
  type DeltaLine,
  deltaToLines,
  findLineIndexAtPosition,
  getLineLength,
  getLineStartPosition,
  getLineText,
  indentOf,
  isCheckedLine,
  isChecklistLine,
  LIST_FORMATS,
  lineFormatOps,
  MAX_LIST_INDENT,
} from "./quill-lines";

// ============================================================================
// Change Detection
// ============================================================================

/**
 * A checkbox click gives a change delta of this shape:
 * { ops: [{ retain: N }, { retain: 1, attributes: { list: "checked" | "unchecked" } }] }
 */
export function didChangeChecklistItemState(changeDelta: unknown): boolean {
  if (!changeDelta || typeof changeDelta !== "object") return false;

  const delta = changeDelta as { ops?: unknown[] };
  if (!Array.isArray(delta.ops) || delta.ops.length === 0) return false;

  const hasInsertOrDelete = delta.ops.some((op) => {
    if (!op || typeof op !== "object") return false;
    const operation = op as { insert?: unknown; delete?: number };
    return operation.insert !== undefined || operation.delete !== undefined;
  });

  if (hasInsertOrDelete) return false;

  const listFormatChanges = delta.ops.filter((op) => {
    if (!op || typeof op !== "object") return false;

    const operation = op as {
      retain?: number;
      attributes?: { list?: string };
    };

    if (operation.retain === undefined) return false;
    if (!operation.attributes) return false;

    const list = operation.attributes.list;
    return list === LIST_FORMATS.CHECKED || list === LIST_FORMATS.UNCHECKED;
  });

  if (listFormatChanges.length !== 1) return false;

  const formatChange = listFormatChanges[0] as { retain?: number };
  return formatChange.retain === 1;
}

/** The toggled line's newline position in a change delta, or -1 if none. */
export function getToggledLinePosition(changeDelta: QuillDelta): number {
  let position = 0;
  for (const op of changeDelta.ops) {
    if (op.retain !== undefined && !op.attributes) {
      position += op.retain;
    } else if (op.retain === 1 && op.attributes) {
      const list = op.attributes.list;
      if (list === LIST_FORMATS.CHECKED || list === LIST_FORMATS.UNCHECKED) {
        return position;
      }
    }
  }
  return -1;
}

export function isChecklistLineAt(delta: QuillDelta, position: number) {
  const lines = deltaToLines(delta.ops);
  const line = lines[findLineIndexAtPosition(lines, position)];
  return !!line && isChecklistLine(line);
}

// ============================================================================
// Checklist Sorting
// ============================================================================

export type ChecklistItem = { indent: number; isChecked: boolean };

/** An item and its sub-items, as the first and last index. */
type Block = [first: number, last: number];

const itemOf = (line: DeltaLine): ChecklistItem => ({
  indent: indentOf(line),
  isChecked: isCheckedLine(line),
});

/** The blocks on the level of the first item, up to a shallower item. */
function siblingBlocks(
  items: ChecklistItem[],
  start: number,
  end: number,
): Block[] {
  const blocks: Block[] = [];
  let first = start;
  while (first <= end && items[first].indent >= items[start].indent) {
    let last = first;
    while (last < end && items[last + 1].indent > items[first].indent) last++;
    blocks.push([first, last]);
    first = last + 1;
  }
  return blocks;
}

const levelEnd = (blocks: Block[]) => blocks[blocks.length - 1][1];

const isAllChecked = (items: ChecklistItem[], [first, last]: Block) =>
  items.slice(first, last + 1).every((item) => item.isChecked);

/**
 * Order of the group's line indices after a toggle. At each nesting level,
 * sibling blocks (a line plus its indented children) keep document order:
 * unchecked blocks first, then checked ones with an unchecked line inside,
 * then the ones with every line checked. The toggled block goes to the end of
 * its own section. Null when the group is already in that order.
 */
function checklistSortOrder(
  lines: DeltaLine[],
  groupStart: number,
  groupEnd: number,
  toggledIndex: number,
): number[] | null {
  const order: number[] = [];
  orderSiblingBlocks(
    lines.map(itemOf),
    groupStart,
    groupEnd,
    toggledIndex,
    order,
  );
  return order.some((lineIndex, k) => lineIndex !== groupStart + k)
    ? order
    : null;
}

function orderSiblingBlocks(
  items: ChecklistItem[],
  start: number,
  end: number,
  toggledIndex: number,
  out: number[],
): void {
  if (start > end) return;
  const unchecked: Block[] = [];
  const checked: Block[] = [];
  const allChecked: Block[] = [];
  const sectionOf = (block: Block) => {
    if (!items[block[0]].isChecked) return unchecked;
    return isAllChecked(items, block) ? allChecked : checked;
  };

  const blocks = siblingBlocks(items, start, end);
  const toggled = blocks.find(([first]) => first === toggledIndex);
  for (const block of blocks)
    if (block !== toggled) sectionOf(block).push(block);
  if (toggled) sectionOf(toggled).push(toggled);

  for (const [first, last] of [...unchecked, ...checked, ...allChecked]) {
    out.push(first);
    orderSiblingBlocks(items, first + 1, last, toggledIndex, out);
  }
  orderSiblingBlocks(items, levelEnd(blocks) + 1, end, toggledIndex, out);
}

/**
 * The checked items that fold away, as [first, last]: at each nesting level,
 * the blocks at its end that have every line checked.
 */
export function findCheckedRuns(
  items: ChecklistItem[],
  start = 0,
  end = items.length - 1,
): Block[] {
  if (start > end) return [];
  const blocks = siblingBlocks(items, start, end);
  let shown = blocks.length;
  while (shown > 0 && isAllChecked(items, blocks[shown - 1])) shown--;
  const runs = blocks
    .slice(0, shown)
    .flatMap(([first, last]) => findCheckedRuns(items, first + 1, last));
  if (shown < blocks.length) runs.push([blocks[shown][0], levelEnd(blocks)]);
  return [...runs, ...findCheckedRuns(items, levelEnd(blocks) + 1, end)];
}

function findNoteCheckedRuns(lines: DeltaLine[]): Block[] {
  const items = lines.map(itemOf);
  const runs: Block[] = [];
  for (let start = 0; start < lines.length; start++) {
    if (!isChecklistLine(lines[start])) continue;
    let end = start;
    while (end + 1 < lines.length && isChecklistLine(lines[end + 1])) end++;
    runs.push(...findCheckedRuns(items, start, end));
    start = end;
  }
  return runs;
}

/**
 * Delta for `updateContents` that re-sorts the toggled item's checklist group:
 * unchecked on top, checked at the bottom. A minimal diff of the group slice,
 * so cursor positions survive. Null when nothing moves.
 */
export function createChecklistSortDelta(
  togglePosition: number,
  currentDelta: QuillDelta,
): QuillDelta | null {
  const lines = deltaToLines(currentDelta.ops);
  const lineIndex = findLineIndexAtPosition(lines, togglePosition);

  if (lineIndex < 0 || lineIndex >= lines.length) return null;
  if (!isChecklistLine(lines[lineIndex])) return null;

  let groupStart = lineIndex;
  while (groupStart > 0 && isChecklistLine(lines[groupStart - 1])) {
    groupStart--;
  }
  let groupEnd = lineIndex;
  while (groupEnd < lines.length - 1 && isChecklistLine(lines[groupEnd + 1])) {
    groupEnd++;
  }

  const order = checklistSortOrder(lines, groupStart, groupEnd, lineIndex);
  if (!order) return null;

  const groupOffset = getLineStartPosition(lines, groupStart);
  let groupLength = 0;
  for (let i = groupStart; i <= groupEnd; i++) {
    groupLength += getLineLength(lines[i]);
  }

  const oldSlice = new Delta(currentDelta.ops as never).slice(
    groupOffset,
    groupOffset + groupLength,
  );
  const newSlice = new Delta();
  for (const idx of order) {
    for (const op of lines[idx].contentOps) newSlice.push(op as never);
    newSlice.push(lines[idx].newlineOp as never);
  }

  const diff = oldSlice.diff(newSlice);
  if (diff.ops.length === 0) return null;

  const result = new Delta().retain(groupOffset);
  for (const op of diff.ops) result.push(op);
  return { ops: result.ops as QuillOp[] };
}

// ============================================================================
// Checklist Drag Reorder
// ============================================================================

/** The line's newline op with its indent shifted by [indentDelta]. */
function shiftedNewlineOp(line: DeltaLine, indentDelta: number): QuillOp {
  if (indentDelta === 0) return line.newlineOp;
  const { indent: _, ...rest } = line.newlineOp.attributes ?? {};
  const indent = indentOf(line) + indentDelta;
  const attributes = { ...rest, ...(indent > 0 ? { indent } : {}) };
  return Object.keys(attributes).length
    ? { insert: "\n", attributes }
    : { insert: "\n" };
}

/**
 * Delta that moves the contiguous lines [fromStart..fromEnd] into [gap]
 * (the position before line [gap], which must lie outside the span),
 * shifting each moved line's indent by [indentDelta].
 */
function buildSpanMoveDelta(
  lines: DeltaLine[],
  fromStart: number,
  fromEnd: number,
  gap: number,
  indentDelta: number,
): QuillDelta {
  const spanStart = getLineStartPosition(lines, fromStart);
  let spanLength = 0;
  const spanOps: QuillOp[] = [];
  for (let i = fromStart; i <= fromEnd; i++) {
    spanLength += getLineLength(lines[i]);
    spanOps.push(
      ...lines[i].contentOps,
      shiftedNewlineOp(lines[i], indentDelta),
    );
  }
  const ops: QuillOp[] = [];

  if (gap > fromEnd + 1) {
    // Moving down: delete the span, then reinsert it before line [gap].
    const insertPos = getLineStartPosition(lines, gap);
    if (spanStart > 0) {
      ops.push({ retain: spanStart });
    }
    ops.push({ delete: spanLength });
    const retainBetween = insertPos - spanStart - spanLength;
    if (retainBetween > 0) {
      ops.push({ retain: retainBetween });
    }
    ops.push(...spanOps);
  } else {
    // Moving up: insert before line [gap], then delete the source span.
    const targetPos = getLineStartPosition(lines, gap);
    if (targetPos > 0) {
      ops.push({ retain: targetPos });
    }
    ops.push(...spanOps);
    const retainToSource = spanStart - targetPos;
    if (retainToSource > 0) {
      ops.push({ retain: retainToSource });
    }
    ops.push({ delete: spanLength });
  }

  return { ops };
}

type ChecklistDropGap = {
  /** Insertion point: the block drops before line [gap]. */
  gap: number;
  minIndent: number;
  maxIndent: number;
};

export type ChecklistDragPlan = {
  lineIndex: number;
  /** Last line of the dragged block (the line plus its indented children). */
  blockEnd: number;
  indent: number;
  groupStart: number;
  groupEnd: number;
  /**
   * Valid insertion gaps, sorted by gap, each with the indent range the
   * dropped block may take there. Includes the block's own boundaries
   * (a no-op unless the indent changes).
   */
  gaps: ChecklistDropGap[];
  /** Ordinal of the group's first line among all checklist lines. */
  groupOrdinal: number;
  text: string;
  checked: boolean;
};

/**
 * Gaps where the block [blockStart..blockEnd] can drop, with the indent
 * range its head line may take at each: at most one level below the line
 * above the gap, deep enough that the line below the gap keeps a parent,
 * and capped so the block's deepest child stays within MAX_LIST_INDENT.
 * Next to one of [folds], its items keep their parent and stay last.
 */
function checklistDropGaps(
  lines: DeltaLine[],
  groupStart: number,
  groupEnd: number,
  blockStart: number,
  blockEnd: number,
  folds: Block[],
): ChecklistDropGap[] {
  const head = indentOf(lines[blockStart]);
  let relMax = 0;
  for (let i = blockStart; i <= blockEnd; i++) {
    relMax = Math.max(relMax, indentOf(lines[i]) - head);
  }
  const foldAt = (index: number) =>
    folds.find(([first, last]) => index >= first && index <= last);
  const lastFold = foldAt(blockEnd);
  /** How much deeper than the head the line below the block may be. */
  const maxBelow = lastFold
    ? indentOf(lines[lastFold[0]]) - head - 1
    : indentOf(lines[blockEnd]) - head + 1;

  const gaps: ChecklistDropGap[] = [];
  for (let g = groupStart; g <= groupEnd + 1; g++) {
    if (g > blockStart && g <= blockEnd) continue;
    // Both own boundaries are the same position once the block is taken out.
    const own = g >= blockStart && g <= blockEnd + 1;
    const aboveIndex = own ? blockStart - 1 : g - 1;
    const belowIndex = own ? blockEnd + 1 : g;
    const above = aboveIndex >= groupStart ? indentOf(lines[aboveIndex]) : null;
    const below = belowIndex <= groupEnd ? indentOf(lines[belowIndex]) : null;
    let maxIndent = Math.min(
      above === null ? 0 : above + 1,
      MAX_LIST_INDENT - relMax,
    );
    let minIndent = below === null ? 0 : Math.max(0, below - maxBelow);
    const foldAbove = foldAt(aboveIndex);
    const foldBelow = foldAt(belowIndex);
    if (foldAbove && foldAbove === foldBelow) continue;
    if (foldAbove)
      maxIndent = Math.min(maxIndent, indentOf(lines[foldAbove[0]]) - 1);
    if (foldBelow)
      minIndent = Math.max(minIndent, indentOf(lines[foldBelow[0]]));
    if (minIndent > maxIndent) continue;
    gaps.push({ gap: g, minIndent, maxIndent });
  }
  return gaps;
}

/**
 * Everything needed to drag the checklist line at [lineIndex]: its group
 * bounds, the allowed insertion gaps, and its content for the drag ghost.
 * Null when the line is not a checklist item or has nowhere to go.
 */
export function getChecklistDragPlan(
  currentDelta: QuillDelta,
  lineIndex: number,
  isFolded = false,
): ChecklistDragPlan | null {
  const lines = deltaToLines(currentDelta.ops);
  if (lineIndex < 0 || lineIndex >= lines.length) return null;
  const line = lines[lineIndex];
  if (!isChecklistLine(line)) return null;

  let groupStart = lineIndex;
  while (groupStart > 0 && isChecklistLine(lines[groupStart - 1])) {
    groupStart--;
  }
  let groupEnd = lineIndex;
  while (groupEnd < lines.length - 1 && isChecklistLine(lines[groupEnd + 1])) {
    groupEnd++;
  }

  const blockEnd = blockEndIndex(lines, lineIndex, groupEnd);
  const gaps = checklistDropGaps(
    lines,
    groupStart,
    groupEnd,
    lineIndex,
    blockEnd,
    isFolded ? findNoteCheckedRuns(lines) : [],
  );
  if (
    gaps.every(
      (g) =>
        g.gap >= lineIndex &&
        g.gap <= blockEnd + 1 &&
        g.minIndent === g.maxIndent,
    )
  ) {
    return null;
  }

  let groupOrdinal = 0;
  for (let i = 0; i < groupStart; i++) {
    if (isChecklistLine(lines[i])) groupOrdinal++;
  }

  return {
    lineIndex,
    blockEnd,
    indent: indentOf(line),
    groupStart,
    groupEnd,
    gaps,
    groupOrdinal,
    text: getLineText(line),
    checked: isCheckedLine(line),
  };
}

/**
 * Map the ordinal of a checklist item (its position among all checklist
 * lines, e.g. a DOM query result index) to its document line index.
 */
export function checklistLineIndexFromOrdinal(
  currentDelta: QuillDelta,
  ordinal: number,
): number {
  const lines = deltaToLines(currentDelta.ops);
  let seen = 0;
  for (let i = 0; i < lines.length; i++) {
    if (isChecklistLine(lines[i])) {
      if (seen === ordinal) return i;
      seen++;
    }
  }
  return -1;
}

/**
 * Delta for `updateContents` that drops the dragged line and its indented
 * children into [gap], all shifted to put the head at [targetIndent]. A gap at
 * the block's own boundaries re-indents in place. Null when the drop changes
 * nothing or the gap falls inside the dragged block.
 */
export function buildChecklistDropDelta(
  currentDelta: QuillDelta,
  lineIndex: number,
  gap: number,
  targetIndent?: number,
): QuillDelta | null {
  const lines = deltaToLines(currentDelta.ops);
  if (lineIndex < 0 || lineIndex >= lines.length) return null;
  if (gap < 0 || gap > lines.length) return null;

  let blockEnd = lineIndex;
  if (isChecklistLine(lines[lineIndex])) {
    let groupEnd = lineIndex;
    while (
      groupEnd < lines.length - 1 &&
      isChecklistLine(lines[groupEnd + 1])
    ) {
      groupEnd++;
    }
    blockEnd = blockEndIndex(lines, lineIndex, groupEnd);
  }

  const indentDelta =
    (targetIndent ?? indentOf(lines[lineIndex])) - indentOf(lines[lineIndex]);
  if (gap >= lineIndex && gap <= blockEnd + 1) {
    if (indentDelta === 0) return null;
    return {
      ops: lineFormatOps(lines.slice(0, blockEnd + 1), (line, i) => {
        if (i < lineIndex) return null;
        const indent = indentOf(line) + indentDelta;
        return { indent: indent > 0 ? indent : null };
      }),
    };
  }
  return buildSpanMoveDelta(lines, lineIndex, blockEnd, gap, indentDelta);
}

// ============================================================================
// Indenting Around Folded Items
// ============================================================================

/**
 * `buildListIndentDelta` while checked items are folded: these go with the
 * item above them and stay at the end of their level. Null when nothing
 * changes or a folded item would get too deep.
 */
export function buildIndentAroundFoldsDelta(
  contents: QuillDelta,
  index: number,
  length: number,
  direction: 1 | -1,
): QuillDelta | null {
  const lines = deltaToLines(contents.ops);
  const folds = findNoteCheckedRuns(lines);
  const isFolded = (at: number) =>
    folds.some(([first, last]) => at >= first && at <= last);
  const change = buildListIndentDelta(
    contents,
    index,
    length,
    direction,
    isFolded,
  );
  if (!change) return null;

  const before = lines.map(indentOf);
  const after = deltaToLines(
    new Delta(contents.ops as never).compose(new Delta(change.ops as never))
      .ops as QuillOp[],
  ).map(indentOf);
  const lineAbove = (from: number, indent: number) => {
    let at = from - 1;
    while (at >= 0 && before[at] > indent) at--;
    return at;
  };

  const placed = folds.map(([first, last]) => {
    const level = before[first];
    let above = lineAbove(first, level);
    // The item above it on its level has left that level.
    if (level && before[above] === level && after[above] !== level)
      above = lineAbove(above, level - 1);
    const shift = before[above] < level ? after[above] - before[above] : 0;
    let gap = above + 1;
    while (
      gap < lines.length &&
      (isFolded(gap) ||
        (after[gap] >= level + shift &&
          (gap < first || isChecklistLine(lines[gap]))))
    )
      gap++;
    for (let at = first; at <= last; at++) after[at] += shift;
    return { first, last, gap };
  });
  if (after.some((indent) => indent > MAX_LIST_INDENT)) return null;

  const order: number[] = [];
  for (let at = 0; at <= lines.length; at++) {
    for (const { first, last } of placed
      .filter(({ gap }) => gap === at)
      .sort((a, b) => after[b.first] - after[a.first]))
      for (let folded = first; folded <= last; folded++) order.push(folded);
    if (at < lines.length && !isFolded(at)) order.push(at);
  }

  const result = new Delta();
  let next = 0;
  const deleteUpTo = (end: number) => {
    for (; next < end; next++) result.delete(getLineLength(lines[next]));
  };
  for (const at of order) {
    const line = lines[at];
    const shift = after[at] - before[at];
    if (isFolded(at) && at !== next) {
      for (const op of [...line.contentOps, shiftedNewlineOp(line, shift)])
        result.push(op as never);
      continue;
    }
    deleteUpTo(at);
    result
      .retain(getLineLength(line) - 1)
      .retain(1, shift ? { indent: after[at] || null } : undefined);
    next = at + 1;
  }
  deleteUpTo(lines.length);
  return { ops: result.chop().ops as QuillOp[] };
}

// ============================================================================
// Uncheck All and Delete Checked Items
// ============================================================================

export function countChecklistItems(contents: QuillDelta) {
  let items = 0;
  let checked = 0;
  for (const line of deltaToLines(contents.ops)) {
    if (!isChecklistLine(line)) continue;
    items++;
    if (isCheckedLine(line)) checked++;
  }
  return { items, checked };
}

/** Null when nothing is checked. */
export function buildUncheckAllDelta(contents: QuillDelta): QuillDelta | null {
  const ops = lineFormatOps(deltaToLines(contents.ops), (line) =>
    isCheckedLine(line) ? { list: LIST_FORMATS.UNCHECKED } : null,
  );
  return ops.length ? { ops } : null;
}

/** Null when nothing is checked. */
export function buildDeleteCheckedDelta(
  contents: QuillDelta,
): QuillDelta | null {
  const lines = deltaToLines(contents.ops);
  if (!lines.some(isCheckedLine)) return null;
  const indents = indentsWithoutChecked(lines);
  const ops: QuillOp[] = [];
  if (lines.every(isCheckedLine))
    ops.push({ insert: "\n", attributes: { list: LIST_FORMATS.UNCHECKED } });
  let cursor = 0;
  let position = 0;
  const retainTo = (offset: number) => {
    if (offset > cursor) ops.push({ retain: offset - cursor });
    cursor = offset;
  };
  lines.forEach((line, i) => {
    const length = getLineLength(line);
    if (isCheckedLine(line)) {
      retainTo(position);
      ops.push({ delete: length });
      cursor += length;
    } else if (indents[i] !== indentOf(line)) {
      retainTo(position + length - 1);
      ops.push({ retain: 1, attributes: { indent: indents[i] || null } });
      cursor++;
    }
    position += length;
  });
  return { ops };
}

function indentsWithoutChecked(lines: DeltaLine[]) {
  const indents: number[] = [];
  const above: DeltaLine[] = [];
  for (const line of lines) {
    if (line.newlineOp.attributes?.list === undefined) {
      above.length = 0;
      indents.push(indentOf(line));
      continue;
    }
    while (above.length && indentOf(above[above.length - 1]) >= indentOf(line))
      above.pop();
    indents.push(indentOf(line) - above.filter(isCheckedLine).length);
    above.push(line);
  }
  return indents;
}
