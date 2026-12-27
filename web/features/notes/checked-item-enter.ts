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
} from "./quill-lines";

type Range = { index: number; length: number };

/**
 * Enter in a checked item puts the text after the caret in a new open item:
 * the next one, or with `isSorted` the last of the open items on its level.
 * With the caret at the item's start, the new one is empty and goes above.
 * Null when `range` isn't in one checked item.
 */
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

/** False when `range` isn't in one checked item. */
export function openItemAfterEnter(quill: QuillInstance, range: Range) {
  const { sortChecklistItems } = usePreferencesStore.getState().editor;
  const opened = buildOpenItemDelta(
    quill.getContents(),
    range,
    sortChecklistItems,
  );
  if (!opened) return false;
  quill.updateContents(opened.delta, "user");
  quill.setSelection(opened.caret, 0, "silent");
  // Quill scrolls to the caret when it gets the focus.
  quill.focus();
  const typedEnd = new Delta(opened.delta.ops as never).transformPosition(
    range.index,
    true,
  );
  linkAddressBefore(quill, typedEnd);
  return true;
}
