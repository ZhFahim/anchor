import 'dart:math' as math;

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show TextSelection;
import 'package:flutter_quill/flutter_quill.dart';

import '../../domain/checklist_blocks.dart';
import '../../domain/note_blocks.dart';
import 'document_lines.dart';

List<ChecklistItem> _itemsOf(Iterable<ParsedLine> lines) => [
  for (final line in lines) (level: line.indent, isChecked: line.isChecked),
];

/// The checked items that fold away in every checklist of the note, as the
/// first and last line of each fold.
List<(int, int)> findCheckedFolds(List<ParsedLine> lines) {
  final folds = <(int, int)>[];
  for (var start = 0; start < lines.length; start++) {
    if (!lines[start].isChecklist) continue;
    final (_, end) = checklistGroupAround(lines, start);
    final items = _itemsOf(lines.getRange(start, end + 1));
    for (final (first, last) in findCheckedRuns(items)) {
      folds.add((start + first, start + last));
    }
    start = end;
  }
  return folds;
}

/// First and last line of the checklist run holding line [index].
(int, int) checklistGroupAround(List<ParsedLine> lines, int index) {
  var start = index;
  var end = index;
  while (start > 0 && lines[start - 1].isChecklist) {
    start--;
  }
  while (end < lines.length - 1 && lines[end + 1].isChecklist) {
    end++;
  }
  return (start, end);
}

/// Last line of [index]'s block: it and the deeper-indented lines after it.
int checklistBlockEnd(List<ParsedLine> lines, int index, int rangeEnd) {
  final base = lines[index].indent;
  var end = index;
  while (end < rangeEnd && lines[end + 1].indent > base) {
    end++;
  }
  return end;
}

class ChecklistGap {
  /// The block drops before line [gap].
  final int gap;
  final int minIndent;
  final int maxIndent;

  const ChecklistGap(this.gap, this.minIndent, this.maxIndent);

  @override
  bool operator ==(Object other) =>
      other is ChecklistGap &&
      other.gap == gap &&
      other.minIndent == minIndent &&
      other.maxIndent == maxIndent;

  @override
  int get hashCode => Object.hash(gap, minIndent, maxIndent);

  @override
  String toString() => 'ChecklistGap($gap, $minIndent..$maxIndent)';
}

/// Gaps where block [blockStart..blockEnd] can drop, including its own
/// boundaries, with the indent range its head line may take at each. Next to
/// one of [folds], its items keep their parent and stay last.
List<ChecklistGap> checklistDropGaps(
  List<ParsedLine> lines,
  int groupStart,
  int groupEnd,
  int blockStart,
  int blockEnd, {
  List<(int, int)> folds = const [],
}) {
  final head = lines[blockStart].indent;
  var maxRelativeIndent = 0;
  for (var i = blockStart; i <= blockEnd; i++) {
    if (lines[i].indent - head > maxRelativeIndent) {
      maxRelativeIndent = lines[i].indent - head;
    }
  }
  (int, int)? foldAt(int index) =>
      folds.where((fold) => index >= fold.$1 && index <= fold.$2).firstOrNull;
  final lastFold = foldAt(blockEnd);
  // How much deeper than the head the line below the block may be.
  final maxBelow = lastFold == null
      ? lines[blockEnd].indent - head + 1
      : lines[lastFold.$1].indent - head - 1;

  final gaps = <ChecklistGap>[];
  for (var g = groupStart; g <= groupEnd + 1; g++) {
    if (g > blockStart && g <= blockEnd) continue;
    // Both own boundaries are the same position once the block is taken out.
    final own = g >= blockStart && g <= blockEnd + 1;
    final aboveIndex = own ? blockStart - 1 : g - 1;
    final belowIndex = own ? blockEnd + 1 : g;
    final above = aboveIndex >= groupStart ? lines[aboveIndex].indent : null;
    final below = belowIndex <= groupEnd ? lines[belowIndex].indent : null;
    var maxIndent = maxListIndent - maxRelativeIndent;
    final aboveCap = above == null ? 0 : above + 1;
    if (aboveCap < maxIndent) maxIndent = aboveCap;
    var minIndent = below == null ? 0 : math.max(0, below - maxBelow);
    final foldAbove = foldAt(aboveIndex);
    final foldBelow = foldAt(belowIndex);
    if (foldAbove != null && foldAbove == foldBelow) continue;
    if (foldAbove != null) {
      maxIndent = math.min(maxIndent, lines[foldAbove.$1].indent - 1);
    }
    if (foldBelow != null) {
      minIndent = math.max(minIndent, lines[foldBelow.$1].indent);
    }
    if (minIndent > maxIndent) continue;
    gaps.add(ChecklistGap(g, minIndent, maxIndent));
  }
  return gaps;
}

/// Moves the line at [fromIndex] so it ends up at [toIndex].
@visibleForTesting
Delta buildLineMoveDelta(
  Document document,
  List<ParsedLine> lines,
  int fromIndex,
  int toIndex,
) {
  return _buildLineMoveDelta(
    document.toDelta(),
    document.length,
    lines,
    fromIndex,
    toIndex,
  );
}

Delta _buildLineMoveDelta(
  Delta delta,
  int docLength,
  List<ParsedLine> lines,
  int fromIndex,
  int toIndex,
) {
  assert(fromIndex != toIndex);
  return _buildSpanMoveDelta(
    delta,
    docLength,
    lines,
    fromIndex,
    fromIndex,
    toIndex > fromIndex ? toIndex + 1 : toIndex,
  );
}

Delta buildBlockReindentDelta(
  List<ParsedLine> lines,
  int fromStart,
  int fromEnd,
  int indentDelta,
) {
  final delta = Delta();
  var cursor = 0;
  for (var i = fromStart; i <= fromEnd; i++) {
    final newlineOffset = lines[i].startOffset + lines[i].length - 1;
    if (newlineOffset > cursor) delta.retain(newlineOffset - cursor);
    delta.retain(1, indentAttributes(lines[i].indent + indentDelta));
    cursor = newlineOffset + 1;
  }
  return delta;
}

Map<String, dynamic>? _withIndent(
  Map<String, dynamic>? attributes,
  int indent,
) {
  final next = {...?attributes}..remove(Attribute.indent.key);
  if (indent > 0) next[Attribute.indent.key] = indent;
  return next.isEmpty ? null : next;
}

ParsedLine _reindented(ParsedLine line, int indent) => ParsedLine(
  startOffset: line.startOffset,
  length: line.length,
  newlineAttributes: _withIndent(line.newlineAttributes, indent),
);

/// Moves lines [fromStart..fromEnd] to before line [gap], which must lie
/// outside the span, shifting their indent by [indentDelta].
Delta buildBlockMoveDelta(
  Document document,
  List<ParsedLine> lines,
  int fromStart,
  int fromEnd,
  int gap, {
  int indentDelta = 0,
}) {
  if (indentDelta == 0) {
    return _buildSpanMoveDelta(
      document.toDelta(),
      document.length,
      lines,
      fromStart,
      fromEnd,
      gap,
    );
  }

  // The re-indent is retain-only: line offsets stay valid for the move.
  final reindent = buildBlockReindentDelta(
    lines,
    fromStart,
    fromEnd,
    indentDelta,
  );
  final patched = [...lines];
  for (var i = fromStart; i <= fromEnd; i++) {
    patched[i] = _reindented(lines[i], lines[i].indent + indentDelta);
  }
  final move = _buildSpanMoveDelta(
    document.toDelta().compose(reindent),
    document.length,
    patched,
    fromStart,
    fromEnd,
    gap,
  );
  return reindent.compose(move);
}

/// Document.compose can't delete the final newline or insert after it.
Delta _buildSpanMoveDelta(
  Delta delta,
  int docLength,
  List<ParsedLine> lines,
  int fromStart,
  int fromEnd,
  int gap,
) {
  assert(gap < fromStart || gap > fromEnd + 1);
  final sourceStart = lines[fromStart].startOffset;
  final sourceEnd = lines[fromEnd].startOffset + lines[fromEnd].length;
  final sourceLength = sourceEnd - sourceStart;

  final move = Delta();
  if (gap > fromEnd + 1) {
    // Move down = pull the lines below the span up in front of it.
    final belowLast = lines[gap - 1];
    final belowStart = sourceEnd;
    final belowEnd = belowLast.startOffset + belowLast.length;
    if (belowEnd < docLength) {
      move.retain(sourceStart);
      delta.slice(belowStart, belowEnd).toList().forEach(move.push);
      move
        ..retain(sourceLength)
        ..delete(belowEnd - belowStart);
    } else {
      move
        ..retain(sourceStart)
        ..delete(sourceLength)
        ..retain(belowEnd - belowStart - 1)
        ..insert('\n', belowLast.newlineAttributes);
      delta.slice(sourceStart, sourceEnd - 1).toList().forEach(move.push);
      move.retain(
        1,
        _attributeDiff(
          belowLast.newlineAttributes,
          lines[fromEnd].newlineAttributes,
        ),
      );
    }
  } else {
    final insertAt = lines[gap].startOffset;
    if (sourceEnd < docLength) {
      move.retain(insertAt);
      delta.slice(sourceStart, sourceEnd).toList().forEach(move.push);
      move
        ..retain(sourceStart - insertAt)
        ..delete(sourceLength);
    } else {
      final lineAbove = lines[fromStart - 1];
      move.retain(insertAt);
      delta.slice(sourceStart, sourceEnd - 1).toList().forEach(move.push);
      move
        ..insert('\n', lines[fromEnd].newlineAttributes)
        ..retain(sourceStart - insertAt - 1)
        ..delete(sourceLength)
        ..retain(
          1,
          _attributeDiff(
            lines[fromEnd].newlineAttributes,
            lineAbove.newlineAttributes,
          ),
        );
    }
  }
  return move;
}

/// At each level the open blocks, then the checked ones with an open line
/// inside, then the ones with every line checked, each in document order with
/// the toggled block last. Null when already in order.
List<int>? checklistSortOrder(
  List<ParsedLine> lines,
  int groupStart,
  int groupEnd,
  int toggledIndex,
) {
  final order = <int>[];
  _orderSiblingBlocks(
    _itemsOf(lines),
    groupStart,
    groupEnd,
    toggledIndex,
    order,
  );
  return _isInOrder(order, groupStart) ? null : order;
}

bool _isInOrder(List<int> order, int groupStart) =>
    order.indexed.every((entry) => entry.$2 == groupStart + entry.$1);

void _orderSiblingBlocks(
  List<ChecklistItem> items,
  int start,
  int end,
  int toggledIndex,
  List<int> out,
) {
  if (start > end) return;
  final open = <ChecklistBlock>[];
  final checked = <ChecklistBlock>[];
  final allChecked = <ChecklistBlock>[];
  void add(ChecklistBlock block) {
    final section = !items[block.$1].isChecked
        ? open
        : isAllChecked(items, block)
        ? allChecked
        : checked;
    section.add(block);
  }

  final blocks = siblingBlocks(items, start, end);
  blocks.where((block) => block.$1 != toggledIndex).forEach(add);
  blocks.where((block) => block.$1 == toggledIndex).forEach(add);

  for (final (first, last) in [...open, ...checked, ...allChecked]) {
    out.add(first);
    _orderSiblingBlocks(items, first + 1, last, toggledIndex, out);
  }
  _orderSiblingBlocks(items, blocks.last.$2 + 1, end, toggledIndex, out);
}

/// Where [offset] is once the lines from [groupStart] on are in [order].
int offsetInOrder(
  List<ParsedLine> lines,
  int groupStart,
  List<int> order,
  int offset,
) {
  final index = lineIndexAt(lines, offset);
  final position = order.indexOf(index);
  if (position == -1) return offset;
  var start = lines[groupStart].startOffset;
  for (final moved in order.take(position)) {
    start += lines[moved].length;
  }
  return start + offset - lines[index].startOffset;
}

/// [order] holds indices into [lines] and must differ from the current order.
Delta buildGroupReorderDelta(
  Document document,
  List<ParsedLine> lines,
  int groupStart,
  List<int> order,
) => _buildReorderDelta(document.toDelta(), lines, groupStart, order);

Delta _buildReorderDelta(
  Delta docDelta,
  List<ParsedLine> lines,
  int groupStart,
  List<int> order,
) {
  final docLength = lines.last.startOffset + lines.last.length;
  final model = [...lines];
  // current[k] = original index of the line now at position groupStart + k.
  final current = [for (var i = 0; i < order.length; i++) groupStart + i];
  Delta? total;

  for (var k = 0; k < order.length; k++) {
    final position = current.indexOf(order[k], k);
    if (position == k) continue;

    final move = _buildLineMoveDelta(
      docDelta,
      docLength,
      model,
      groupStart + position,
      groupStart + k,
    );
    docDelta = docDelta.compose(move);
    total = total == null ? move : total.compose(move);

    current
      ..removeAt(position)
      ..insert(k, order[k]);
    final moved = model.removeAt(groupStart + position);
    model.insert(groupStart + k, moved);
    var offset = lines[groupStart].startOffset;
    for (var i = groupStart; i <= groupStart + order.length - 1; i++) {
      model[i] = ParsedLine(
        startOffset: offset,
        length: model[i].length,
        newlineAttributes: model[i].newlineAttributes,
      );
      offset += model[i].length;
    }
  }

  return total!;
}

/// [buildListIndentDelta] while checked items are folded: these go with the
/// item above them and stay at the end of their level. Null when nothing
/// changes or a folded item would get too deep.
({Delta change, TextSelection selection})? buildIndentAroundFoldsDelta(
  Document document,
  List<ParsedLine> lines,
  TextSelection selection, {
  required bool increase,
}) {
  final folds = findCheckedFolds(lines);
  bool isFolded(int index) =>
      folds.any((fold) => index >= fold.$1 && index <= fold.$2);
  final indents = shiftedIndents(
    lines,
    selection.start,
    selection.end,
    increase: increase,
    isLeftOut: isFolded,
  );
  int lineAbove(int index, int indent) {
    var above = index - 1;
    while (above >= 0 && lines[above].indent > indent) {
      above--;
    }
    return above;
  }

  final foldsAt = <int, List<(int, int)>>{};
  for (final (first, last) in folds) {
    final level = lines[first].indent;
    var above = lineAbove(first, level);
    final hasLeftLevel =
        level > 0 &&
        above >= 0 &&
        lines[above].indent == level &&
        indents[above] != level;
    if (hasLeftLevel) above = lineAbove(above, level - 1);
    final shift = above >= 0 && lines[above].indent < level
        ? indents[above] - lines[above].indent
        : 0;
    bool isAboveFold(int index) =>
        isFolded(index) ||
        indents[index] >= level + shift &&
            (index < first || lines[index].isChecklist);
    var gap = above + 1;
    while (gap < lines.length && isAboveFold(gap)) {
      gap++;
    }
    for (var i = first; i <= last; i++) {
      indents[i] += shift;
    }
    (foldsAt[gap] ??= []).add((first, last));
  }
  if (indents.any((indent) => indent > maxListIndent)) return null;
  final reindent = buildReindentDelta(lines, indents);
  if (reindent == null) return null;

  final order = <int>[];
  for (var index = 0; index <= lines.length; index++) {
    final foldsHere = [...?foldsAt[index]]
      ..sort((a, b) {
        final byLevel = indents[b.$1] - indents[a.$1];
        return byLevel == 0 ? a.$1 - b.$1 : byLevel;
      });
    for (final (first, last) in foldsHere) {
      for (var i = first; i <= last; i++) {
        order.add(i);
      }
    }
    if (index < lines.length && !isFolded(index)) order.add(index);
  }
  if (_isInOrder(order, 0)) return (change: reindent, selection: selection);

  final reindented = [
    for (final (i, line) in lines.indexed) _reindented(line, indents[i]),
  ];
  final move = _buildReorderDelta(
    document.toDelta().compose(reindent),
    reindented,
    0,
    order,
  );
  return (
    change: reindent.compose(move),
    selection: selection.copyWith(
      baseOffset: offsetInOrder(lines, 0, order, selection.baseOffset),
      extentOffset: offsetInOrder(lines, 0, order, selection.extentOffset),
    ),
  );
}

/// Opens the checked item [index], which Enter has just split off its
/// neighbor. [isSorted] also moves it, without its sub-items, after the open
/// items of its level. `start` is where the item is then.
({Delta change, int start}) buildOpenItemDelta(
  Document document,
  List<ParsedLine> lines,
  int index, {
  required bool isSorted,
}) {
  final line = lines[index];
  final open = {Attribute.list.key: Attribute.unchecked.value};
  final change = Delta()
    ..retain(line.startOffset + line.length - 1)
    ..retain(1, open);
  final gap = isSorted ? _openItemsEnd(lines, index) : index;
  if (gap == index) return (change: change, start: line.startOffset);

  final opened = [...lines];
  opened[index] = ParsedLine(
    startOffset: line.startOffset,
    length: line.length,
    newlineAttributes: {...?line.newlineAttributes, ...open},
  );
  final move = _buildSpanMoveDelta(
    document.toDelta().compose(change),
    document.length,
    opened,
    index,
    index,
    gap,
  );
  final above = lines[gap < index ? gap : gap - 1];
  return (
    change: change.compose(move),
    start: gap < index
        ? above.startOffset
        : above.startOffset + above.length - line.length,
  );
}

/// Null unless [index] is an empty item with only checked ones after it on its
/// level.
({Delta change, int caret})? buildLineBelowCheckedDelta(
  List<ParsedLine> lines,
  int index,
) {
  final item = lines[index];
  if (!item.isChecklist || item.length > 1) return null;
  final level = item.indent;
  bool isOnLevel(int lineIndex) =>
      lineIndex < lines.length &&
      lines[lineIndex].isChecklist &&
      lines[lineIndex].indent == level;
  var lastIndex = index;
  while (isOnLevel(lastIndex + 1) && lines[lastIndex + 1].isChecked) {
    lastIndex = checklistBlockEnd(lines, lastIndex + 1, lines.length - 1);
  }
  if (lastIndex == index || isOnLevel(lastIndex + 1)) return null;

  final last = lines[lastIndex];
  final lineBreak = last.startOffset + last.length - 1;
  final change = Delta()
    ..retain(item.startOffset)
    ..delete(1)
    ..retain(lineBreak - item.startOffset - 1)
    ..insert('\n', last.newlineAttributes)
    ..retain(1, {
      Attribute.list.key: level > 0 ? item.listType : null,
      if (last.indent > 0) ...indentAttributes(level > 0 ? level - 1 : 0),
    });
  return (change: change, caret: lineBreak);
}

/// Null unless [offset] is the end of a list item with sub-items.
({Delta change, int caret})? buildItemBelowSubItemsDelta(
  List<ParsedLine> lines,
  int offset,
) {
  final index = lineIndexAt(lines, offset);
  final item = lines[index];
  final lastIndex = checklistBlockEnd(lines, index, lines.length - 1);
  if (item.listType == null ||
      lastIndex == index ||
      offset != item.startOffset + item.length - 1) {
    return null;
  }
  final last = lines[lastIndex];
  final lineBreak = last.startOffset + last.length - 1;
  final change = Delta()
    ..retain(lineBreak)
    ..insert('\n', last.newlineAttributes)
    ..retain(1, {
      Attribute.list.key: item.listType,
      ...indentAttributes(item.indent),
    });
  return (change: change, caret: lineBreak + 1);
}

/// The gap after the last open item next to item [index], or before the first
/// item when none is open.
int _openItemsEnd(List<ParsedLine> lines, int index) {
  final (groupStart, groupEnd) = checklistGroupAround(lines, index);
  final level = lines[index].indent;
  var first = index;
  while (first > groupStart && lines[first - 1].indent >= level) {
    first--;
  }
  var gap = first;
  for (var i = first; i <= groupEnd && lines[i].indent >= level; i++) {
    final isOpen = i != index && !lines[i].isChecked;
    i = checklistBlockEnd(lines, i, lines.length - 1);
    if (isOpen) gap = i + 1;
  }
  return gap;
}

Delta? buildUncheckAllDelta(List<ParsedLine> lines) {
  final delta = Delta();
  var cursor = 0;
  for (final line in lines) {
    if (!line.isChecked) continue;
    final newlineOffset = line.startOffset + line.length - 1;
    if (newlineOffset > cursor) delta.retain(newlineOffset - cursor);
    delta.retain(1, {Attribute.list.key: Attribute.unchecked.value});
    cursor = newlineOffset + 1;
  }
  return cursor > 0 ? delta : null;
}

/// An open item under a deleted one moves up a level for each deleted item
/// above it. A note of only checked items keeps one empty item.
Delta? buildDeleteCheckedDelta(List<ParsedLine> lines) {
  if (!lines.any((line) => line.isChecked)) return null;
  final indents = _indentsWithoutChecked(lines);
  var tail = lines.length;
  while (tail > 0 && lines[tail - 1].isChecked) {
    tail--;
  }

  final delta = Delta();
  var cursor = 0;
  void retainTo(int offset) {
    if (offset > cursor) delta.retain(offset - cursor);
    cursor = offset;
  }

  final endsChecked = tail < lines.length;
  for (var i = 0; i < tail; i++) {
    final line = lines[i];
    if (line.isChecked) {
      retainTo(line.startOffset);
      delta.delete(line.length);
      cursor += line.length;
    } else if (indents[i] != line.indent && !(endsChecked && i == tail - 1)) {
      retainTo(line.startOffset + line.length - 1);
      delta.retain(1, indentAttributes(indents[i]));
      cursor++;
    }
  }
  if (!endsChecked) return delta;

  // Document.compose can't delete the final newline.
  final last = lines.last;
  final finalNewline = last.startOffset + last.length - 1;
  final kept = tail > 0 ? lines[tail - 1] : null;
  final keptNewline = kept == null ? 0 : kept.startOffset + kept.length - 1;
  retainTo(keptNewline);
  delta
    ..delete(finalNewline - keptNewline)
    ..retain(
      1,
      _attributeDiff(
        last.newlineAttributes,
        kept == null
            ? {Attribute.list.key: Attribute.unchecked.value}
            : _withIndent(kept.newlineAttributes, indents[tail - 1]),
      ),
    );
  return delta;
}

List<int> _indentsWithoutChecked(List<ParsedLine> lines) {
  final indents = <int>[];
  final above = <ParsedLine>[];
  for (final line in lines) {
    if (line.listType == null) {
      above.clear();
      indents.add(line.indent);
      continue;
    }
    while (above.isNotEmpty && above.last.indent >= line.indent) {
      above.removeLast();
    }
    indents.add(line.indent - above.where((item) => item.isChecked).length);
    above.add(line);
  }
  return indents;
}

Map<String, dynamic>? _attributeDiff(
  Map<String, dynamic>? from,
  Map<String, dynamic>? to,
) {
  final diff = <String, dynamic>{};
  for (final key in {...?from?.keys, ...?to?.keys}) {
    final before = from?[key];
    final after = to?[key];
    if (before != after) diff[key] = after;
  }
  return diff.isEmpty ? null : diff;
}
