import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/widgets.dart' show TextSelection;
import 'package:flutter_quill/flutter_quill.dart';

import 'editor_format.dart';

class CopiedNoteText {
  CopiedNoteText._(this.formatted, {required this.endsInLine});

  factory CopiedNoteText.of(Document document, TextSelection selection) {
    final (start, end) = (selection.start, selection.end);
    final first = document.queryChild(start);
    final firstLine = first.node;
    final text = document.toDelta();
    if (firstLine is Line &&
        first.offset > 0 &&
        first.offset + end - start == firstLine.length) {
      return CopiedNoteText._(text.slice(start, end - 1), endsInLine: true);
    }
    final copied = text.slice(start, end);
    final parts = copied.toList().map((op) => op.data);
    final endsInLine = !_endsWithBreak(parts.lastOrNull);
    if (endsInLine && parts.any(_hasBreak)) {
      final lastLine = document.queryChild(end).node;
      copied.insert('\n', lastLine is Line ? lineFormats(lastLine) : null);
    }
    return CopiedNoteText._(copied, endsInLine: endsInLine);
  }

  /// Several lines end in a break with the last line's kind, also when
  /// [endsInLine].
  final Delta formatted;

  /// Whether the copy ends before the break of its last line.
  final bool endsInLine;
}

bool _hasBreak(Object? part) => part is String && part.contains('\n');

bool _endsWithBreak(Object? part) => part is String && part.endsWith('\n');
