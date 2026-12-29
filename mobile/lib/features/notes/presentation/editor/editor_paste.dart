import 'dart:math' as math;

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'copied_note_text.dart';
import 'editor_format.dart';
import 'html_to_note_text.dart';

extension EditorPaste on QuillController {
  /// The line rules must match `NoteClipboard` on the web.
  bool pasteHtml(String html, {String? plainText}) {
    final place = _PastePlace.of(document, selection.start, selection.end);
    if (place == null || place.isInCode) return false;
    final pasted = htmlToNoteText(html);
    if (_isPlain(pasted)) return false;
    final isOwnCopy = isAnchorCopy(html);
    _putInFormatted(
      pasted,
      place,
      isOwnCopy: isOwnCopy,
      endsInLine:
          isOwnCopy &&
          plainText != null &&
          plainText.isNotEmpty &&
          !plainText.endsWith('\n'),
    );
    return true;
  }

  bool pasteCopied(
    CopiedNoteText copied,
    int start,
    int end, {
    required String plainText,
  }) {
    final place = _PastePlace.of(document, start, end);
    if (place == null) return false;
    if (place.isInCode || _isPlain(copied.formatted)) {
      return pasteText(plainText, start, end);
    }
    _putInFormatted(
      copied.formatted,
      place,
      isOwnCopy: true,
      endsInLine: copied.endsInLine,
    );
    return true;
  }

  /// [endsInLine] is known only for Anchor's own copies.
  void _putInFormatted(
    Delta copied,
    _PastePlace place, {
    required bool isOwnCopy,
    required bool endsInLine,
  }) {
    var pasted = copied;
    final keepsKinds = isOwnCopy && _hasLineKind(copied);
    Map<String, dynamic>? lastLine;
    final last = pasted.last;
    final lastText = last.data;
    if (lastText is String && lastText.endsWith('\n')) {
      final lastFormats = lineFormatsOf(last.attributes);
      final dropsBreak = isOwnCopy
          ? endsInLine || place.rest == 0
          : place.rest == 0 || lastFormats.isEmpty;
      if (dropsBreak) {
        pasted = pasted.compose(
          Delta()
            ..retain(_textLength(pasted) - 1)
            ..delete(1),
        );
        if ((endsInLine || place.rest == 0) &&
            (keepsKinds || lastFormats.isNotEmpty)) {
          lastLine = lastFormats;
        }
      }
    }
    final isAbove = isOwnCopy && !endsInLine && place.isBeforeText;
    _putIn(
      pasted,
      place,
      line: isAbove ? const {} : place.line,
      next: isAbove || keepsKinds ? const {} : _nextLineOf(place.line),
      lastLine: lastLine,
    );
  }

  bool pasteText(String text, int start, int end) {
    final place = _PastePlace.of(document, start, end);
    if (place == null || text.isEmpty) return false;
    _putIn(
      Delta()..insert(text.replaceAll(_lineEnd, '\n')),
      place,
      line: place.line,
      next: _nextLineOf(place.line),
      textFormats: place.isInCode ? null : _formatsAt(place),
    );
    return true;
  }

  Map<String, dynamic>? _formatsAt(_PastePlace place) {
    final hasSelection = place.end > place.start;
    final from = hasSelection ? place.offset : math.max(place.offset - 1, 0);
    final style = from < place.caretLine.length - 1
        ? place.caretLine.collectStyle(from, 1).mergeAll(toggledStyle)
        : toggledStyle;
    final formats = {
      for (final format in style.values)
        if ((format.scope == AttributeScope.inline ||
                format.key == highlightKey) &&
            format.value != null)
          format.key: format.value,
    };
    final linkAfter = place.rest == 0
        ? null
        : place.endLine
              .collectStyle(place.endOffset, 1)
              .attributes[Attribute.link.key]
              ?.value;
    if (formats[Attribute.link.key] != linkAfter) {
      formats.remove(Attribute.link.key);
    }
    return formats.isEmpty ? null : formats;
  }

  void _putIn(
    Delta pasted,
    _PastePlace place, {
    required Map<String, dynamic> line,
    required Map<String, dynamic> next,
    Map<String, dynamic>? textFormats,
    Map<String, dynamic>? lastLine,
  }) {
    final text = _withLineFormats(
      pasted,
      line: line,
      hasTextBefore: place.offset > 0,
      next: next,
      textFormats: textFormats,
    );
    final firstBreak = text
        .toList()
        .where((op) => _hasBreak(op.data))
        .firstOrNull;
    final hasBreak = firstBreak != null;
    var tail = <String, dynamic>{
      if (!identical(place.endLine, place.caretLine) &&
          place.endOffset > 0) ...{
        ..._clearing(lineFormats(place.endLine)),
        ...place.line,
      },
    };
    if (lastLine != null && (hasBreak || place.isLineEmpty)) {
      tail = {
        ..._clearing(lineFormats(place.endLine)),
        ..._clearing(place.line),
        ...lastLine,
      };
    } else if (hasBreak && !place.isBeforeText) {
      tail = {...tail, ..._nextLineChange(place.line)};
    }

    final change = Delta();
    if (_isCode(firstBreak?.attributes) && !place.isInCode) {
      change
        ..retain(place.start - place.offset)
        ..retain(place.offset, _noTextFormats);
    } else {
      change.retain(place.start);
    }
    change.delete(place.end - place.start);
    for (final op in text.toList()) {
      change.push(op);
    }
    if (tail.isNotEmpty) {
      change
        ..retain(place.rest, _isCode(tail) ? _noTextFormats : null)
        ..retain(1, tail);
    }
    change.trim();
    if (change.isNotEmpty) compose(change, selection, ChangeSource.local);
    updateSelection(
      TextSelection.collapsed(offset: place.start + _textLength(text)),
      ChangeSource.local,
    );
  }
}

class _PastePlace {
  _PastePlace._(
    this.start,
    this.end,
    this.caretLine,
    this.offset,
    this.endLine,
    this.endOffset,
  );

  static _PastePlace? of(Document document, int start, int end) {
    final caret = document.queryChild(start);
    final selectionEnd = document.queryChild(end);
    final caretLine = caret.node;
    final endLine = selectionEnd.node;
    if (caretLine is! Line || endLine is! Line) return null;
    return _PastePlace._(
      start,
      end,
      caretLine,
      caret.offset,
      endLine,
      selectionEnd.offset,
    );
  }

  final int start;
  final int end;
  final Line caretLine;

  final int offset;
  final Line endLine;

  final int endOffset;

  late final Map<String, dynamic> line = lineFormats(caretLine);

  bool get isInCode => _isCode(line);
  bool get isLineEmpty => caretLine.length <= 1;
  bool get isBeforeText => offset == 0 && rest > 0;

  int get rest => endLine.length - 1 - endOffset;
}

bool _isPlain(Delta pasted) =>
    pasted.isEmpty || pasted.length == 1 && pasted.first.data == '\n';

bool _hasLineKind(Delta text) =>
    text.toList().any((op) => lineFormatsOf(op.attributes).isNotEmpty);

bool _hasBreak(Object? data) => data is String && data.contains('\n');

bool _isCode(Map<String, dynamic>? formats) =>
    formats?[Attribute.codeBlock.key] != null;

final _noTextFormats = {
  for (final key in [...textStyleKeys, Attribute.link.key]) key: null,
};

final _lineEnd = RegExp(r'\r\n?');

/// A delta's own length is its number of parts.
int _textLength(Delta text) =>
    text.toList().fold(0, (length, op) => length + (op.length ?? 0));

Map<String, dynamic>? _textFormatsOf(Map<String, dynamic>? attributes) {
  final formats = {
    for (final MapEntry(:key, :value) in (attributes ?? const {}).entries)
      if (!lineFormatKeys.contains(key)) key: value,
  };
  return formats.isEmpty ? null : formats;
}

Map<String, dynamic> _clearing(Map<String, dynamic> formats) => {
  for (final key in formats.keys) key: null,
};

Map<String, dynamic> _nextLineOf(Map<String, dynamic> line) {
  if (_isCode(line)) return line;
  final list = line[Attribute.list.key];
  if (list != null) {
    return {
      Attribute.list.key: list == Attribute.checked.value
          ? Attribute.unchecked.value
          : list,
      if (line[Attribute.indent.key] != null)
        Attribute.indent.key: line[Attribute.indent.key],
    };
  }
  return line[Attribute.blockQuote.key] != null
      ? {Attribute.blockQuote.key: true}
      : const {};
}

Map<String, dynamic> _nextLineChange(Map<String, dynamic> line) {
  if (line[Attribute.header.key] != null) return {Attribute.header.key: null};
  if (line[Attribute.list.key] == Attribute.checked.value) {
    return {Attribute.list.key: Attribute.unchecked.value};
  }
  return const {};
}

Delta _withLineFormats(
  Delta pasted, {
  required Map<String, dynamic> line,
  required bool hasTextBefore,
  required Map<String, dynamic> next,
  Map<String, dynamic>? textFormats,
}) {
  final formatted = Delta();
  var isFirst = true;
  for (final op in pasted.toList()) {
    final text = op.data;
    if (text is! String) {
      formatted.push(op);
      continue;
    }
    final ownLine = lineFormatsOf(op.attributes);
    final ownFormats = _textFormatsOf(op.attributes) ?? textFormats;
    for (final (index, part) in text.split('\n').indexed) {
      if (index > 0) {
        final keepsOwn =
            ownLine.isNotEmpty &&
            !(isFirst && hasTextBefore && line.isNotEmpty);
        final lineFormats = keepsOwn
            ? ownLine
            : isFirst
            ? line
            : next;
        formatted.insert('\n', lineFormats.isEmpty ? null : lineFormats);
        isFirst = false;
      }
      if (part.isNotEmpty) formatted.insert(part, ownFormats);
    }
  }
  return formatted;
}
