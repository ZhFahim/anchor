import 'dart:async';

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../../../core/motion/haptics.dart';
import 'editor_format.dart';
import 'editor_link.dart';
import 'editor_text_menu.dart';
import 'markdown_shortcuts.dart';
import 'note_text_controller.dart';
import 'undoable_edit.dart';

/// What typing, pasting and the keyboard's corrections do to the text besides
/// putting it in: shortcuts, links and kept formatting.
class EditorTyping {
  EditorTyping({
    required NoteTextController controller,
    required TextEditingValue? Function() keyboardValue,
    required bool Function() isChecklistSorted,
    required ValueChanged<int> onSlash,
  }) : _controller = controller,
       _keyboardValue = keyboardValue,
       _isChecklistSorted = isChecklistSorted,
       _onSlash = onSlash;

  final NoteTextController _controller;

  /// The text and caret the keyboard has; null while none is open.
  final TextEditingValue? Function() _keyboardValue;

  final bool Function() _isChecklistSorted;

  /// Gets where a "/" is typed.
  final ValueChanged<int> _onSlash;

  bool _isApplying = false;
  bool _isDisposed = false;

  void dispose() => _isDisposed = true;

  /// Makes an edit of the app's own, without the shortcuts and links that
  /// typing gets.
  void apply(VoidCallback edit) {
    _isApplying = true;
    try {
      edit();
    } finally {
      _isApplying = false;
    }
  }

  /// For Quill's `onReplaceText`: false when the change is made here instead.
  /// Quill sends typing one character at a time, a paste all at once, and a
  /// word the keyboard corrects as the part that changed.
  bool replaceText(int index, int length, Object? data) {
    if (data == '' && length == 1 && _isBackspaceAtLineStart(index)) {
      return !_controller.handleBackspaceAtLineStart(index + 1);
    }
    if (_isApplying || data is! String || data.isEmpty) return true;
    if (length > 0 && index + length == _controller.document.length) {
      _replaceKeepingLastBreak(index, length, data);
      return false;
    }
    if (data.length > 1 && _pasteTyped(index, length, data)) return false;
    final isRewrite =
        data.length > 1 && length > 0 && _replaceChanged(index, length, data);
    if (data == '/') _onSlash(index);
    if (data == '`') {
      final caret = index + 1;
      scheduleMicrotask(() => _afterBacktick(caret));
    }
    final isTyped = data.length == 1 || length > 0;
    if (_typedBreak.hasMatch(data) || isTyped && _enter.hasMatch(data)) {
      final caret = index + data.length;
      scheduleMicrotask(() => _afterTyping(caret, isTyped: isTyped));
    }
    return !isRewrite;
  }

  /// Keeps the line break every note ends with, which Quill can't take out,
  /// when a keyboard replaces text up to the end.
  void _replaceKeepingLastBreak(int index, int length, String data) {
    final text = data.endsWith('\n')
        ? data.substring(0, data.length - 1)
        : data;
    _controller.replaceText(
      index,
      length - 1,
      text,
      TextSelection.collapsed(offset: index + text.length),
    );
  }

  /// The keyboard's text and caret when the change is the keyboard's own,
  /// null for one the app or Quill makes, such as a paste.
  TextEditingValue? _keyboardChange(int index, int length, String data) {
    final value = _keyboardValue();
    if (value == null) return null;
    final after = _controller.document.toPlainText().replaceRange(
      index,
      index + length,
      data,
    );
    // Without the last line break when the keyboard replaced that too.
    return value.text == after || '${value.text}\n' == after ? value : null;
  }

  /// Replaces only the words that differ, so the others keep their
  /// formatting. False when nothing is kept.
  bool _replaceChanged(int index, int length, String data) {
    final keyboard = _keyboardChange(index, length, data);
    if (keyboard == null) return false;
    final old = _controller.document.getPlainText(index, length);
    final caret = keyboard.selection;
    if (old == data) {
      _controller.updateSelection(caret, ChangeSource.local);
      return true;
    }
    final changes = (Delta()..insert(old)).diff(Delta()..insert(data));
    if (!changes.toList().any((op) => op.isRetain)) return false;
    final edits = <({int at, int deleted, String inserted})>[];
    var at = 0;
    for (final op in changes.toList()) {
      if (op.isRetain) {
        at += op.length!;
        continue;
      }
      final deleted = op.isDelete ? op.length! : 0;
      final inserted = op.isInsert ? op.data! as String : '';
      final last = edits.lastOrNull;
      if (last != null && last.at + last.deleted == at) {
        edits.last = (
          at: last.at,
          deleted: last.deleted + deleted,
          inserted: last.inserted + inserted,
        );
      } else {
        edits.add((at: at, deleted: deleted, inserted: inserted));
      }
      at += deleted;
    }
    // From the end, so earlier offsets stay valid.
    for (final (order, edit) in edits.reversed.indexed) {
      final start = index + edit.at;
      apply(
        () => _controller.replaceText(
          start,
          edit.deleted,
          edit.inserted,
          order == edits.length - 1
              ? caret
              : TextSelection.collapsed(offset: start + edit.inserted.length),
        ),
      );
    }
    return true;
  }

  /// The menu's Paste: an address goes in as a link.
  Future<bool> pasteClipboardAddress() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final selection = _controller.selection;
    if (_isDisposed || !selection.isValid) return false;
    return _pasteAddress(
      selection.start,
      selection.end - selection.start,
      clip?.text ?? '',
    );
  }

  /// Apple's Paste and a keyboard's clipboard put text in as if typed. An
  /// address goes in as a link, and words copied from a note keep their
  /// formatting.
  bool _pasteTyped(int index, int length, String data) {
    final selection = _controller.selection;
    // Quill sends only what changed: over a selection, the start the pasted
    // text shares with it is left out.
    final isOverSelection =
        !selection.isCollapsed &&
        index >= selection.start &&
        index + length == selection.end;
    final start = isOverSelection ? selection.start : index;
    final end = index + length;
    final text = isOverSelection
        ? _controller.document.getPlainText(start, index - start) + data
        : data;
    final formatting = EditorTextMenu.copiedFormatting(text);
    if (formatting == null) return _pasteAddress(start, end - start, text);
    apply(
      () => _controller.replaceText(
        start,
        end - start,
        formatting,
        TextSelection.collapsed(offset: start + text.length),
      ),
    );
    return true;
  }

  bool _pasteAddress(int start, int length, String text) {
    var isLinked = false;
    apply(() => isLinked = _controller.pasteAddress(start, length, text));
    return isLinked;
  }

  bool _isBackspaceAtLineStart(int index) {
    final selection = _controller.selection;
    return !_isApplying &&
        !_controller.readOnly &&
        selection.end == index + 1 &&
        (selection.isCollapsed || selection.start == index) &&
        _controller.document.getPlainText(index, 1) == '\n';
  }

  /// Runs once Quill has moved the caret past what was typed.
  void _afterTyping(int caret, {required bool isTyped}) {
    if (_isDisposed) return;
    final selection = _controller.selection;
    if (!selection.isCollapsed || selection.baseOffset != caret) return;
    if (_isCodeCarriedOver(caret)) _controller.typePlainNext();
    var end = caret - 1;
    if (isTyped) {
      _controller.endLastStepWith(origin: end, () {
        final change = _controller.openItemAfterEnter(
          caret,
          isSorted: _isChecklistSorted(),
        );
        if (change == null) return false;
        end = change.transformPosition(end, force: false);
        return true;
      });
    }
    if (_controller.ownUndoStep(_controller.applyMarkdownShortcut)) {
      Haptics.selection();
    } else if (isTyped) {
      _controller.ownUndoStep(() => _controller.linkTypedAddress(end));
    }
  }

  /// Quill starts a new line with the formatting of the last one. Inline code
  /// goes on only where Enter split it.
  bool _isCodeCarriedOver(int caret) =>
      _controller.toggledStyle.containsKey(Attribute.inlineCode.key) &&
      _controller.document.getPlainText(caret - 1, 1) == '\n' &&
      !_controller.isInlineCodeAt(caret);

  void _afterBacktick(int caret) {
    if (_isDisposed) return;
    final selection = _controller.selection;
    if (!selection.isCollapsed || selection.baseOffset != caret) return;
    if (_controller.ownUndoStep(_controller.applyInlineCodeShortcut)) {
      Haptics.selection();
    }
  }
}

final _typedBreak = RegExp(r'^\S*[ \u00a0\n]$');

/// Enter, with the words the keyboard corrects at it.
final _enter = RegExp(r'^[^\n]*\n$');
