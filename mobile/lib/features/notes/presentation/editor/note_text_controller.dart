import 'package:dart_quill_delta/dart_quill_delta.dart';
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

  @override
  void undo() {
    if (!hasUndo) return;
    final stack = document.history.stack;
    super.undo();
    _leaveInlineCode(stack.redo.last);
  }

  @override
  void redo() {
    if (!hasRedo) return;
    final stack = document.history.stack;
    final edit = stack.redo.last;
    super.redo();
    _leaveInlineCode(edit);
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
