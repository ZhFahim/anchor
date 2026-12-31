import type { Translate } from "@/i18n/translate";
import { findCheckedRuns } from "../../quill-checklist";

export interface CheckedFold {
  /** 1-based, among the editor's blocks. */
  block: number;
  /** 1-based, among the list's items. */
  first: number;
  last: number;
}

export interface ListItem {
  list: string | null;
  indent: number;
}

const isChecklistItem = ({ list }: ListItem) =>
  list === "checked" || list === "unchecked";

/** [blocks]: each list's items, and null for any other block. */
export function findCheckedFolds(
  blocks: (readonly ListItem[] | null)[],
): CheckedFold[] {
  const folds: CheckedFold[] = [];
  blocks.forEach((items, blockIndex) => {
    if (!items) return;
    for (let start = 0; start < items.length; ) {
      if (!isChecklistItem(items[start])) {
        start++;
        continue;
      }
      let end = start;
      while (end + 1 < items.length && isChecklistItem(items[end + 1])) end++;
      const checklist = items.slice(start, end + 1).map((item) => ({
        indent: item.indent,
        isChecked: item.list === "checked",
      }));
      for (const [first, last] of findCheckedRuns(checklist))
        folds.push({
          block: blockIndex + 1,
          first: start + first + 1,
          last: start + last + 1,
        });
      start = end + 1;
    }
  });
  return folds;
}

export function checkedFoldStyles(
  scope: string,
  folds: CheckedFold[],
  isFolded: boolean,
): string {
  return folds
    .map(({ block, first, last }) => {
      const list = `${scope} .ql-editor > :nth-child(${block}) >`;
      const firstItem = `${list} li:nth-child(${first})`;
      if (!isFolded) return `${firstItem}{margin-top:var(--fold-row)}`;
      return [
        `${firstItem}{margin-top:var(--fold-row);height:0;padding-block:0;overflow:hidden;visibility:hidden}`,
        last > first
          ? `${list} li:nth-child(n+${first + 1}):nth-child(-n+${last}){display:none}`
          : "",
      ].join("");
    })
    .join("\n");
}

export const foldCount = (fold: CheckedFold) => fold.last - fold.first + 1;

export const checkedItemsLabel = (t: Translate, count: number) =>
  t("editorCheckedItems", { count });
