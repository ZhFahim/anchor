import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'markdown_shortcuts.dart';

/// Quill's controller, with Undo and Redo that leave the caret where typing can
/// go on.
class NoteTextController extends QuillController {
  NoteTextController({
    required super.document,
    required super.selection,
    // ignore: experimental_member_use
    super.config,
    super.onReplaceText,
  });

  final _stepCarets = Expando<({int undone, int redone})>();

  /// Makes [edit] part of the last Undo step and ends the step. Its Undo then
  /// puts the caret where [origin], a place in the text now, was before the
  /// step, and its Redo where [edit] leaves it.
  bool endLastStepWith(bool Function() edit, {required int origin}) {
    final history = document.history;
    final steps = history.stack.undo;
    final undone = steps.lastOrNull?.transformPosition(origin, force: false);
    final lastRecorded = history.lastRecorded;
    history.lastRecorded = DateTime.now().millisecondsSinceEpoch;
    final didEdit = edit();
    history.lastRecorded = didEdit ? 0 : lastRecorded;
    if (didEdit) {
      _stepCarets[steps.last] = (
        undone: undone ?? origin,
        redone: selection.baseOffset,
      );
    }
    return didEdit;
  }

  @override
  void undo() {
    if (!hasUndo) return;
    final stack = document.history.stack;
    final carets = _stepCarets[stack.undo.last];
    super.undo();
    _stepCarets[stack.redo.last] = carets;
    _putCaretAt(carets?.undone);
    _leaveInlineCode(stack.redo.last);
  }

  @override
  void redo() {
    if (!hasRedo) return;
    final stack = document.history.stack;
    final edit = stack.redo.last;
    final carets = _stepCarets[edit];
    super.redo();
    _stepCarets[stack.undo.last] = carets;
    _putCaretAt(carets?.redone);
    _leaveInlineCode(edit);
  }

  void _putCaretAt(int? offset) {
    if (offset == null) return;
    updateSelection(
      TextSelection.collapsed(offset: offset),
      ChangeSource.local,
    );
  }

  /// [edit] is what was undone or redone. When that was typing code, more
  /// code can follow.
  void _leaveInlineCode(Delta edit) {
    final caret = selection.baseOffset;
    final isTypedCode = edit.toList().any(
      (op) => op.isInsert && op.hasAttribute(Attribute.inlineCode.key),
    );
    if (isTypedCode || caret == 0 || !isInlineCodeAt(caret - 1)) return;
    if (!isInlineCodeAt(caret)) typePlainNext();
  }
}
