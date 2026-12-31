import Delta from "quill-delta";
import { usePreferencesStore } from "@/features/preferences/store";
import { linkAddressBefore } from "./link-utils";
import type { QuillDelta, QuillInstance, QuillOp } from "./quill";
import {
  blockEndIndex,
  type DeltaLine,
  deltaToLines,
  findLineIndexAtPosition,
  getLineLength,
  getLineStartPosition,
  indentOf,
  isCheckedLine,
  isChecklistLine,
  isFoldedAway,
} from "./quill-lines";

type Range = { index: number; length: number };

/** Null when `range` isn't in one checked item. */
export function buildOpenItemDelta(
  contents: QuillDelta,
  range: Range,
  isSorted: boolean,
): { delta: QuillDelta; caret: number } | null {
  const lines = deltaToLines(contents.ops);
  const index = findLineIndexAtPosition(lines, range.index);
  const line = lines[index];
  if (!line || !isCheckedLine(line)) return null;
  const start = getLineStartPosition(lines, index);
  const lineBreak = start + getLineLength(line) - 1;
  const rangeEnd = range.index + range.length;
  if (rangeEnd > lineBreak) return null;

  const isAbove = range.index === start && rangeEnd < lineBreak;
  const taken = (isAbove ? rangeEnd : lineBreak) - range.index;
  const item = new Delta(contents.ops as never)
    .slice(isAbove ? lineBreak : rangeEnd, lineBreak)
    .insert("\n", { ...line.newlineOp.attributes, list: "unchecked" });

  const nextTo = isAbove ? index : index + 1;
  const gap = isSorted ? openItemsEnd(lines, index) : nextTo;
  const gapStart = getLineStartPosition(lines, gap);
  const isBefore = gap <= index;
  const change = isBefore
    ? new Delta()
        .retain(gapStart)
        .concat(item)
        .retain(range.index - gapStart)
        .delete(taken)
    : new Delta()
        .retain(range.index)
        .delete(taken)
        .retain(gapStart - range.index - taken)
        .concat(item);
  const itemStart = isBefore ? gapStart : gapStart - taken;
  return {
    delta: { ops: change.ops as QuillOp[] },
    caret: isAbove && !isSorted ? range.index + 1 : itemStart,
  };
}

/**
 * The gap after the last open item next to item `index`, or before the first
 * item when none is open.
 */
function openItemsEnd(lines: DeltaLine[], index: number): number {
  const level = indentOf(lines[index]);
  const isNextTo = (line: DeltaLine | undefined) =>
    !!line && isChecklistLine(line) && indentOf(line) >= level;
  let first = index;
  while (isNextTo(lines[first - 1])) first--;
  let gap = first;
  for (let i = first; isNextTo(lines[i]); ) {
    const end = blockEndIndex(lines, i, lines.length - 1);
    if (!isCheckedLine(lines[i])) gap = end + 1;
    i = end + 1;
  }
  return gap;
}

/** Null unless the line is an empty item with only checked ones after it on its level. */
export function buildLineBelowCheckedDelta(
  contents: QuillDelta,
  index: number,
): { delta: QuillDelta; caret: number } | null {
  const lines = deltaToLines(contents.ops);
  const itemIndex = findLineIndexAtPosition(lines, index);
  const item = lines[itemIndex];
  if (!item || !isChecklistLine(item) || getLineLength(item) > 1) return null;
  const level = indentOf(item);
  const isOnLevel = (line: DeltaLine | undefined) =>
    !!line && isChecklistLine(line) && indentOf(line) === level;
  let lastIndex = itemIndex;
  while (isOnLevel(lines[lastIndex + 1]) && isCheckedLine(lines[lastIndex + 1]))
    lastIndex = blockEndIndex(lines, lastIndex + 1, lines.length - 1);
  if (lastIndex === itemIndex || isOnLevel(lines[lastIndex + 1])) return null;

  const last = lines[lastIndex];
  const lineBreak =
    getLineStartPosition(lines, lastIndex) + getLineLength(last) - 1;
  const change = new Delta()
    .retain(index)
    .delete(1)
    .retain(lineBreak - index - 1)
    .insert("\n", last.newlineOp.attributes)
    .retain(1, {
      list: level ? item.newlineOp.attributes?.list : null,
      ...(indentOf(last) && { indent: level > 1 ? level - 1 : null }),
    });
  return { delta: { ops: change.ops as QuillOp[] }, caret: lineBreak };
}

/** Null unless `index` is the end of an item with sub-items. */
export function buildItemBelowSubItemsDelta(
  contents: QuillDelta,
  index: number,
): { delta: QuillDelta; caret: number } | null {
  const lines = deltaToLines(contents.ops);
  const itemIndex = findLineIndexAtPosition(lines, index);
  const item = lines[itemIndex];
  const lastIndex = blockEndIndex(lines, itemIndex, lines.length - 1);
  if (
    lastIndex === itemIndex ||
    index !== getLineStartPosition(lines, itemIndex + 1) - 1
  )
    return null;
  const lineBreak = getLineStartPosition(lines, lastIndex + 1) - 1;
  const change = new Delta()
    .retain(lineBreak)
    .insert("\n", lines[lastIndex].newlineOp.attributes)
    .retain(1, {
      list: item.newlineOp.attributes?.list,
      indent: indentOf(item) || null,
    });
  return { delta: { ops: change.ops as QuillOp[] }, caret: lineBreak + 1 };
}

function openLine(
  quill: QuillInstance,
  { delta, caret }: { delta: QuillDelta; caret: number },
) {
  quill.updateContents(delta, "user");
  quill.setSelection(caret, 0, "silent");
  // Quill scrolls to the caret when it gets the focus.
  quill.focus();
}

export function stepOutBelowChecked(quill: QuillInstance, index: number) {
  if (!usePreferencesStore.getState().editor.sortChecklistItems) return false;
  const steppedOut = buildLineBelowCheckedDelta(quill.getContents(), index);
  if (!steppedOut) return false;
  openLine(quill, steppedOut);
  return true;
}

/** False unless `index` is the end of an item whose sub-items are folded. */
export function openItemBelowFolded(quill: QuillInstance, index: number) {
  const [next] = quill.getLine(index + 1);
  if (!next || !isFoldedAway(next.domNode)) return false;
  const opened = buildItemBelowSubItemsDelta(quill.getContents(), index);
  if (!opened) return false;
  openLine(quill, opened);
  linkAddressBefore(quill, index);
  return true;
}

/** False when `range` isn't in one checked item. */
export function openItemAfterEnter(quill: QuillInstance, range: Range) {
  const { sortChecklistItems } = usePreferencesStore.getState().editor;
  const opened = buildOpenItemDelta(
    quill.getContents(),
    range,
    sortChecklistItems,
  );
  if (!opened) return false;
  openLine(quill, opened);
  const typedEnd = new Delta(opened.delta.ops as never).transformPosition(
    range.index,
    true,
  );
  linkAddressBefore(quill, typedEnd);
  return true;
}
