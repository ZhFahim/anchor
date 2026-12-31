import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../domain/note_blocks.dart';
import 'checklist_fold.dart';
import 'checklist_lines.dart';
import 'document_lines.dart';
import 'line_kind.dart';

/// Notes store a highlight's name, never a color.
const String highlightKey = 'highlight';

/// What Clear formatting takes off; links and line styles stay.
final List<String> textStyleKeys = [
  Attribute.bold.key,
  Attribute.italic.key,
  Attribute.underline.key,
  Attribute.strikeThrough.key,
  Attribute.inlineCode.key,
  highlightKey,
  Attribute.color.key,
  Attribute.background.key,
  Attribute.size.key,
  Attribute.font.key,
];

/// The styles that go on in a new line.
final List<Attribute> _keptStyles = [
  Attribute.bold,
  Attribute.italic,
  Attribute.underline,
  Attribute.strikeThrough,
];

final List<String> lineFormatKeys = [
  Attribute.header.key,
  Attribute.list.key,
  Attribute.blockQuote.key,
  Attribute.indent.key,
  Attribute.codeBlock.key,
];

Map<String, dynamic> lineFormats(Line line) =>
    lineFormatsOf(line.style.toJson());

Map<String, dynamic> lineFormatsOf(Map<String, dynamic>? attributes) => {
  for (final key in lineFormatKeys)
    if (attributes?[key] != null) key: attributes![key],
};

/// The highlight attribute for [name]; null removes it.
Attribute<String?> highlightAttribute(String? name) =>
    Attribute<String?>(highlightKey, AttributeScope.inline, name);

LineKind lineKindOf(Map<String, dynamic>? attributes) {
  final list = attributes?[Attribute.list.key];
  if (isChecklistValue(list)) return LineKind.checklist;
  if (list == 'bullet') return LineKind.bullet;
  if (list == 'ordered') return LineKind.numbered;
  return switch (attributes?[Attribute.header.key]) {
    1 => LineKind.h1,
    2 => LineKind.h2,
    3 => LineKind.h3,
    _ when attributes?[Attribute.blockQuote.key] != null => LineKind.quote,
    _ when attributes?[Attribute.codeBlock.key] != null => LineKind.code,
    _ => LineKind.text,
  };
}

LineKind lineKindOfLine(Line line) => lineKindOf(line.style.toJson());

Map<String, dynamic> lineAttributesChange(
  LineKind kind,
  Map<String, dynamic>? current,
) => {
  for (final MapEntry(:key, :value) in lineAttributesOf(kind).entries)
    if (value != null || (current?.containsKey(key) ?? false)) key: value,
};

Map<String, dynamic> lineAttributesOf(LineKind kind) => {
  Attribute.header.key: switch (kind) {
    LineKind.h1 => 1,
    LineKind.h2 => 2,
    LineKind.h3 => 3,
    _ => null,
  },
  Attribute.list.key: switch (kind) {
    LineKind.checklist => Attribute.unchecked.value,
    LineKind.bullet => Attribute.ul.value,
    LineKind.numbered => Attribute.ol.value,
    _ => null,
  },
  Attribute.blockQuote.key: kind == LineKind.quote ? true : null,
  Attribute.codeBlock.key: kind == LineKind.code ? true : null,
  if (!kind.isList) Attribute.indent.key: null,
};

bool _isBlankText(ParsedLine line) =>
    line.length == 1 && lineKindOf(line.newlineAttributes) == LineKind.text;

extension EditorFormat on QuillController {
  Style get _style => getSelectionStyle();

  /// Quill's selection style gives an empty line the style of the line above it.
  LineKind get lineKind {
    final line = document.queryChild(selection.start).node;
    return line is Line ? lineKindOfLine(line) : LineKind.text;
  }

  /// A selection ending at the very start of a line leaves that line out.
  void setLineKind(LineKind kind) {
    final lines = parseDocumentLines(document);
    final first = lineIndexAt(lines, selection.start);
    var last = lineIndexAt(lines, selection.end);
    if (first < 0 || last < 0) return;
    if (last > first && selection.end == lines[last].startOffset) last--;
    final touched = lines.sublist(first, last + 1);
    final isAll = touched.every(
      (line) => lineKindOf(line.newlineAttributes) == kind,
    );
    final target = isAll ? LineKind.text : kind;
    final change = Delta();
    var cursor = 0;
    for (final line in touched) {
      final attributes = lineAttributesChange(target, line.newlineAttributes);
      if (attributes.isEmpty) continue;
      final newline = line.startOffset + line.length - 1;
      if (newline > cursor) change.retain(newline - cursor);
      change.retain(1, attributes);
      cursor = newline + 1;
    }
    if (change.isEmpty) return;
    compose(change, selection, ChangeSource.local);
  }

  void startLineAtTop(LineKind kind) {
    if (!_isBlankText(parseDocumentLines(document).first)) {
      // Composed as is: Quill's insert rules would copy line 1's style.
      compose(Delta()..insert('\n'), selection, ChangeSource.local);
    }
    updateSelection(
      const TextSelection.collapsed(offset: 0),
      ChangeSource.local,
    );
    setLineKind(kind);
  }

  void addFirstLine(String text) {
    final first = document.root.children.first;
    final isBlank =
        first is Line &&
        first.length == 1 &&
        lineKindOfLine(first) == LineKind.text;
    // Composed as is: Quill's insert rules would copy line 1's style.
    compose(
      Delta()..insert(isBlank ? text : '$text\n'),
      selection,
      ChangeSource.local,
    );
    updateSelection(
      const TextSelection.collapsed(offset: 0),
      ChangeSource.local,
    );
  }

  /// Null when the first line isn't plain text.
  String? removeFirstLine() {
    final first = document.root.children.first;
    if (first is! Line ||
        lineKindOfLine(first) != LineKind.text ||
        first.children.any((leaf) => leaf is! QuillText)) {
      return null;
    }
    final text = first.toPlainText();
    // The note always keeps its last line break.
    final length = first.isLast ? first.length - 1 : first.length;
    compose(Delta()..delete(length), selection, ChangeSource.local);
    return text.substring(0, text.length - 1);
  }

  /// False when Backspace should join the line to the one above. Puts the caret
  /// at the start of the line otherwise.
  bool handleBackspaceAtLineStart(int offset) {
    final query = document.queryChild(offset);
    if (query.node is! Line || query.offset != 0) return false;
    final lines = parseDocumentLines(document);
    final index = lineIndexAt(lines, offset);
    if (index < 0 || lines[index].startOffset != offset) return false;
    final line = lines[index];
    final kind = lineKindOf(line.newlineAttributes);
    if (kind == LineKind.text) return false;
    final Delta change;
    var caret = offset;
    if (index == 1 && _isBlankText(lines.first)) {
      // Phone keyboards may send nothing for Backspace on the first line.
      change = Delta()..delete(1);
      caret = 0;
    } else if (kind.isList && line.indent > 0) {
      _outdentLineAt(offset);
      return true;
    } else if (kind == LineKind.code &&
        index > 0 &&
        lineKindOf(lines[index - 1].newlineAttributes) == LineKind.code) {
      return false;
    } else {
      change = Delta()
        ..retain(line.startOffset + line.length - 1)
        ..retain(
          1,
          lineAttributesChange(LineKind.text, line.newlineAttributes),
        );
    }
    compose(change, selection, ChangeSource.local);
    updateSelection(TextSelection.collapsed(offset: caret), ChangeSource.local);
    return true;
  }

  bool isOn(Attribute attribute) => _style.isOn(attribute);

  void toggleInline(Attribute attribute) {
    formatSelection(
      isOn(attribute) ? Attribute.clone(attribute, null) : attribute,
    );
  }

  List<Attribute> get keptStyles => _keptStyles.where(_style.isOn).toList();

  void keepStyles(List<Attribute> styles) {
    toggledStyle = const Style();
    final current = keptStyles;
    final toggled = {
      for (final style in _keptStyles)
        if (styles.contains(style) && !current.contains(style))
          style.key: style
        else if (current.contains(style) && !styles.contains(style))
          style.key: Attribute.clone(style, null),
    };
    forceToggledStyle(
      lineKind == LineKind.code ? const Style() : Style.attr(toggled),
    );
  }

  /// Any text style in the selection, or on the text typed at the caret.
  bool get hasTextStyle {
    bool hasStyle(Style style) =>
        style.attributes.keys.any(textStyleKeys.contains);
    if (lineKind == LineKind.code) return false;
    if (selection.isCollapsed) return hasStyle(_style);
    return getAllSelectionStyles().any(hasStyle);
  }

  void clearTextStyles() {
    if (selection.isCollapsed) {
      for (final key in textStyleKeys) {
        if (_style.attributes[key] case final attribute?) {
          formatSelection(Attribute.clone(attribute, null));
        }
      }
      return;
    }
    final off = {for (final key in textStyleKeys) key: null};
    final text = document.getPlainText(
      selection.start,
      selection.end - selection.start,
    );
    // A line break takes line styles only.
    final change = Delta()..retain(selection.start);
    for (final part in text.split('\n').indexed) {
      if (part.$1 > 0) change.retain(1);
      if (part.$2.isNotEmpty) change.retain(part.$2.length, off);
    }
    compose(change, selection, ChangeSource.local);
  }

  /// Null unless all of the selection has the same one.
  String? get highlight => _style.highlight;

  void setHighlight(String? name) => formatSelection(highlightAttribute(name));

  void indentBy(int delta) {
    if (delta == 0) return;
    final change = buildListIndentDelta(
      parseDocumentLines(document),
      selection.start,
      selection.end,
      increase: delta > 0,
    );
    if (change == null) return;
    compose(change, selection, ChangeSource.local);
  }

  void _outdentLineAt(int offset) {
    updateSelection(
      TextSelection.collapsed(offset: offset),
      ChangeSource.local,
    );
    indentSelection(false);
  }

  int get indentLevel => _style.attributes.indentLevel;

  /// Opens the item Enter has just made in a checked one, with [caret] after
  /// the line break. Null when Enter was in any other line.
  Delta? openItemAfterEnter(int caret, {required bool isSorted}) {
    if (!_isCheckedAt(caret) || !_isCheckedAt(caret - 1)) return null;
    final lines = parseDocumentLines(document);
    final below = lineIndexAt(lines, caret);
    if (lines[below].startOffset != caret) return null;
    // Enter at an item's start makes the empty one above it.
    final isAbove = lines[below - 1].length == 1 && lines[below].length > 1;
    final (:change, :start) = buildOpenItemDelta(
      document,
      lines,
      isAbove ? below - 1 : below,
      isSorted: isSorted,
    );
    final styles = keptStyles;
    compose(change, selection, ChangeSource.local);
    if (isSorted || !isAbove) {
      updateSelection(
        TextSelection.collapsed(offset: start),
        ChangeSource.local,
      );
    }
    keepStyles(styles);
    return change;
  }

  bool stepOutBelowChecked(int offset) {
    final lines = parseDocumentLines(document);
    final steppedOut = buildLineBelowCheckedDelta(
      lines,
      lineIndexAt(lines, offset),
    );
    if (steppedOut == null) return false;
    compose(steppedOut.change, selection, ChangeSource.local);
    updateSelection(
      TextSelection.collapsed(offset: steppedOut.caret),
      ChangeSource.local,
    );
    return true;
  }

  /// Enter in an item whose sub-items are folded: opens an item after them, or
  /// moves an empty one up a level with them. False elsewhere.
  bool enterAboveFolded(int offset) {
    final next = document.queryChild(offset + 1).node;
    if (next is! Line || !isFoldedLine(next)) return false;
    final lines = parseDocumentLines(document);
    final item = lines[lineIndexAt(lines, offset)];
    final opened = buildItemBelowSubItemsDelta(lines, offset);
    if (opened == null || item.isChecked) return false;
    if (item.length == 1) {
      if (item.indent == 0) return false;
      _outdentLineAt(offset);
      return true;
    }
    compose(opened.change, selection, ChangeSource.local);
    updateSelection(
      TextSelection.collapsed(offset: opened.caret),
      ChangeSource.local,
    );
    return true;
  }

  bool _isCheckedAt(int offset) {
    final line = document.queryChild(offset).node;
    return line is Line &&
        line.style.attributes[Attribute.list.key]?.value ==
            Attribute.checked.value;
  }

  /// Puts the caret on a new empty line of [kind] at the end of the note. A
  /// new checklist item goes above the checked items that end it, and on the
  /// level of their parent after checked sub-items.
  void appendLine(LineKind kind) {
    final lines = parseDocumentLines(document);
    var at = lines.length;
    int? parentLevel;
    final checkedRun = findCheckedFolds(lines).lastOrNull;
    if (kind == LineKind.checklist && checkedRun?.$2 == lines.length - 1) {
      final first = checkedRun!.$1;
      if (lines[first].indent == 0) {
        at = first;
      } else {
        parentLevel = lines[first].indent - 1;
      }
    }
    final ParsedLine line;
    if (at == lines.length && parentLevel == null && lines.last.length == 1) {
      line = lines.last;
    } else {
      // Composed as is: Quill's insert rules would copy the line's style.
      final offset = at == lines.length
          ? lines.last.startOffset + lines.last.length - 1
          : lines[at].startOffset;
      compose(
        Delta()
          ..retain(offset)
          ..insert(
            '\n',
            at == lines.length ? lines.last.newlineAttributes : null,
          ),
        selection,
        ChangeSource.local,
      );
      line = parseDocumentLines(document)[at];
    }
    final caret = TextSelection.collapsed(offset: line.startOffset);
    final change = {
      ...lineAttributesChange(kind, line.newlineAttributes),
      if (parentLevel != null) ...indentAttributes(parentLevel),
    };
    if (change.isNotEmpty) {
      compose(
        Delta()
          ..retain(line.startOffset + line.length - 1)
          ..retain(1, change),
        caret,
        ChangeSource.local,
      );
    }
    // compose keeps the old caret where it was.
    updateSelection(caret, ChangeSource.local);
  }
}

extension StyleFormat on Style {
  bool isOn(Attribute attribute) =>
      attributes[attribute.key]?.value == attribute.value;

  String? get highlight => switch (attributes[highlightKey]?.value) {
    final String name => name,
    _ => null,
  };
}
