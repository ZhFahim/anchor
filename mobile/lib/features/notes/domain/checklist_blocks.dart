typedef ChecklistItem = ({int level, bool isChecked});

/// An item and its sub-items, as the first and last index.
typedef ChecklistBlock = (int, int);

/// The blocks on the level of item [start], up to a shallower item.
List<ChecklistBlock> siblingBlocks(
  List<ChecklistItem> items,
  int start,
  int end,
) {
  final blocks = <ChecklistBlock>[];
  var first = start;
  while (first <= end && items[first].level >= items[start].level) {
    var last = first;
    while (last < end && items[last + 1].level > items[first].level) {
      last++;
    }
    blocks.add((first, last));
    first = last + 1;
  }
  return blocks;
}

bool isAllChecked(List<ChecklistItem> items, ChecklistBlock block) =>
    items.getRange(block.$1, block.$2 + 1).every((item) => item.isChecked);

/// The checked items that fold away: on each level, the blocks at its end that
/// have every line checked.
List<ChecklistBlock> findCheckedRuns(List<ChecklistItem> items) =>
    _checkedRunsIn(items, 0, items.length - 1);

List<ChecklistBlock> _checkedRunsIn(
  List<ChecklistItem> items,
  int start,
  int end,
) {
  if (start > end) return const [];
  final blocks = siblingBlocks(items, start, end);
  final levelEnd = blocks.last.$2;
  var shown = blocks.length;
  while (shown > 0 && isAllChecked(items, blocks[shown - 1])) {
    shown--;
  }
  return [
    for (final (first, last) in blocks.take(shown))
      ..._checkedRunsIn(items, first + 1, last),
    if (shown < blocks.length) (blocks[shown].$1, levelEnd),
    ..._checkedRunsIn(items, levelEnd + 1, end),
  ];
}
