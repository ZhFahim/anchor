import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show UndoHistoryController;
import 'package:flutter_quill/flutter_quill.dart';

import 'copied_note_text.dart';
import 'markdown_shortcuts.dart';
import 'undoable_edit.dart';

/// A change outside the text that belongs to one of its Undo steps.
class OutsideChange {
  const OutsideChange({
    required this.isDone,
    required this.isUndone,
    required this.undo,
    required this.redo,
  });

  final bool Function() isDone;

  final bool Function() isUndone;

  final VoidCallback undo;
  final VoidCallback redo;
}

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
  final _outsideChanges = Expando<OutsideChange>();

  void addToLastStep(OutsideChange change) {
    final step = document.history.stack.undo.lastOrNull;
    if (step != null) _outsideChanges[step] = change;
  }

  bool get undoesOutsideChange =>
      hasUndo &&
      (_outsideChanges[document.history.stack.undo.last]?.isDone() ?? false);

  bool get redoesOutsideChange =>
      hasRedo &&
      (_outsideChanges[document.history.stack.redo.last]?.isUndone() ?? false);

  void undoWith(UndoHistoryController history) =>
      undoesOutsideChange ? undo() : history.undo();

  void redoWith(UndoHistoryController history) =>
      redoesOutsideChange ? redo() : history.redo();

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
    if (didEdit) keepStepCarets(undone: undone ?? origin);
    return didEdit;
  }

  bool ownStepFromCaret(bool Function() edit) {
    final undone = selection.baseOffset;
    final didEdit = ownUndoStep(edit);
    if (didEdit) keepStepCarets(undone: undone);
    return didEdit;
  }

  /// Undo of the last step puts the caret at [undone], Redo where it is now.
  void keepStepCarets({required int undone}) {
    _stepCarets[document.history.stack.undo.last] = (
      undone: undone,
      redone: selection.baseOffset,
    );
  }

  static CopiedNoteText? _copied;

  CopiedNoteText? copyOf(String text) =>
      text.isNotEmpty && text == pastePlainText ? _copied : null;

  bool get isOnEmptyLine {
    if (!selection.isCollapsed) return false;
    final line = document.queryChild(selection.baseOffset).node;
    return line is Line && line.length == 1;
  }

  /// In an empty line Quill adds the styles of the text above.
  @override
  Style getSelectionStyle() {
    final style = super.getSelectionStyle();
    if (!isOnEmptyLine) return style;
    return Style.attr({
      for (final MapEntry(:key, :value) in style.attributes.entries)
        if (!value.isInline || toggledStyle.containsKey(key)) key: value,
    });
  }

  @override
  void notifyListeners() {
    _clearLineOffsets();
    super.notifyListeners();
  }

  /// Quill doesn't update a text's place in its line when another one comes or
  /// goes before it.
  void _clearLineOffsets() {
    for (final node in document.root.children) {
      for (final line in node is Block ? node.children : [node]) {
        if (line is Line) line.children.firstOrNull?.clearOffsetCache();
      }
    }
  }

  @override
  bool clipboardSelection(bool copy) {
    // Quill empties the clipboard first, also with nothing to copy.
    if (selection.isCollapsed) return false;
    final copied = CopiedNoteText.of(document, selection);
    // ignore: experimental_member_use
    final isCopied = super.clipboardSelection(copy);
    _copied = copied;
    return isCopied;
  }

  @override
  void undo() {
    if (!hasUndo) return;
    final stack = document.history.stack;
    final edit = stack.undo.last;
    final carets = _stepCarets[edit];
    final outside = _outsideChanges[edit];
    final selectionBefore = selection;
    document.undo();
    _stepCarets[stack.redo.last] = carets;
    _outsideChanges[stack.redo.last] = outside;
    _placeCaret(carets?.undone, edit, selectionBefore);
    _leaveInlineCode(stack.redo.last);
    outside?.undo();
  }

  @override
  void redo() {
    if (!hasRedo) return;
    final stack = document.history.stack;
    final edit = stack.redo.last;
    final carets = _stepCarets[edit];
    final outside = _outsideChanges[edit];
    final selectionBefore = selection;
    document.redo();
    _stepCarets[stack.undo.last] = carets;
    _outsideChanges[stack.undo.last] = outside;
    _placeCaret(carets?.redone, edit, selectionBefore);
    _leaveInlineCode(edit);
    outside?.redo();
  }

  void _placeCaret(int? saved, Delta edit, TextSelection selectionBefore) {
    final caret = saved ?? _endOfTextChange(edit);
    updateSelection(
      caret == null ? selectionBefore : TextSelection.collapsed(offset: caret),
      ChangeSource.local,
    );
  }

  static int? _endOfTextChange(Delta edit) {
    int? end;
    var offset = 0;
    for (final op in edit.toList()) {
      if (!op.isDelete) offset += op.length ?? 0;
      if (!op.isRetain) end = offset;
    }
    return end;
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
