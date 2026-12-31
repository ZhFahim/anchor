import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
// ignore: experimental_member_use
import 'package:flutter_quill/internal.dart' show ClipboardServiceProvider;

import '../../../../core/motion/haptics.dart';
import 'copied_note_text.dart';
import 'editor_format.dart';
import 'editor_link.dart';
import 'editor_paste.dart';
import 'editor_text_menu.dart';
import 'markdown_shortcuts.dart';
import 'note_text_controller.dart';
import 'undoable_edit.dart';
import 'word_corrections.dart';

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
    if (!_isApplying && data is String) _keepStyles(index, length, data);
    if (data == '' && length == 1 && _isBackspaceAtLineStart(index)) {
      return !_controller.handleBackspaceAtLineStart(index + 1);
    }
    if (_isApplying || data is! String || data.isEmpty) return true;
    if (data == '\n' &&
        length == 0 &&
        (_stepOutBelowChecked(index) || _enterAboveFolded(index))) {
      return false;
    }
    if (length > 0 && _isToTheEnd(index, length)) {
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

  /// After Enter and a deletion Quill goes on in the styles of the text before
  /// the caret, whatever the toolbar shows.
  void _keepStyles(int index, int length, String data) {
    final isEnter = _enter.hasMatch(data) && !_isToTheEnd(index, length);
    if (!isEnter && data.isNotEmpty) return;
    final styles = _controller.keptStyles;
    final toggled = _controller.toggledStyle;
    // Quill would format the line break too.
    if (isEnter) _controller.toggledStyle = const Style();
    scheduleMicrotask(() {
      if (_isDisposed || !_controller.selection.isCollapsed) return;
      if (isEnter || _controller.isOnEmptyLine) {
        _controller.keepStyles(styles);
      } else if (toggled.isNotEmpty) {
        _controller.forceToggledStyle(toggled);
      }
    });
  }

  bool _isToTheEnd(int index, int length) =>
      index + length == _controller.document.length;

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

  bool _replaceChanged(int index, int length, String data) {
    final keyboard = _keyboardChange(index, length, data);
    if (keyboard == null) return false;
    final old = _controller.document.getPlainText(index, length);
    if (old == data) {
      _controller.updateSelection(keyboard.selection, ChangeSource.local);
      return true;
    }
    final corrections = findWordCorrections(old, data);
    if (corrections == null) return false;
    // From the end, so earlier offsets stay valid.
    for (final (order, word) in corrections.reversed.indexed) {
      final start = index + word.at;
      final isLast = order == corrections.length - 1;
      apply(
        () => _controller.replaceText(
          start,
          word.length,
          word.corrected,
          isLast
              ? keyboard.selection
              : TextSelection.collapsed(offset: start + word.corrected.length),
          // The keyboard would get the half corrected text back.
          // ignore: experimental_member_use
          shouldNotifyListeners: isLast,
        ),
      );
    }
    return true;
  }

  Future<void> pasteClipboard() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final html = await _clipboardHtml();
    final selection = _controller.selection;
    if (_isDisposed || !selection.isValid) return;
    final (start, end) = (selection.start, selection.end);
    final text = clip?.text ?? '';
    if (_pasteAddress(start, end - start, text)) return;
    _controller.ownUndoStep(() {
      if (html != null && _controller.pasteHtml(html, plainText: text)) {
        return true;
      }
      return _pasteWords(_controller.copyOf(text), text, start, end);
    });
  }

  Future<String?> _clipboardHtml() async {
    try {
      // ignore: experimental_member_use
      return await ClipboardServiceProvider.instance.getHtmlText();
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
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
    final copied =
        EditorTextMenu.copyOf(text) ??
        (_severalWords.hasMatch(text) ? _controller.copyOf(text) : null);
    // A text shortcut puts its address in place of a word that isn't selected.
    final isPaste = length == 0 || isOverSelection;
    if (isPaste && _pasteAddress(start, end - start, text)) return true;
    if (copied == null && !_addsLines(start, end, text)) return false;
    return _controller.ownUndoStep(() => _pasteWords(copied, text, start, end));
  }

  /// A keyboard that corrects several lines replaces whole lines.
  bool _addsLines(int start, int end, String text) =>
      _lines.hasMatch(text) &&
      !_controller.document.getPlainText(start, end - start).contains('\n');

  bool _pasteWords(CopiedNoteText? copied, String text, int start, int end) =>
      copied == null
      ? _controller.pasteText(text, start, end)
      : _controller.pasteCopied(copied, start, end, plainText: text);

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

  bool _stepOutBelowChecked(int index) =>
      _isChecklistSorted() &&
      _controller.ownStepFromCaret(
        () => _controller.stepOutBelowChecked(index),
      );

  bool _enterAboveFolded(int index) {
    final didEnter = _controller.ownStepFromCaret(
      () => _controller.enterAboveFolded(index),
    );
    if (didEnter) {
      _controller.ownUndoStep(() => _controller.linkTypedAddress(index));
    }
    return didEnter;
  }

  /// Runs once Quill has moved the caret past what was typed.
  void _afterTyping(int caret, {required bool isTyped}) {
    if (_isDisposed) return;
    final selection = _controller.selection;
    if (!selection.isCollapsed || selection.baseOffset != caret) return;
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
    final styles = _controller.keptStyles;
    if (_controller.ownUndoStep(_controller.applyMarkdownShortcut)) {
      _controller.keepStyles(styles);
      Haptics.selection();
    } else if (isTyped) {
      _controller.ownUndoStep(() => _controller.linkTypedAddress(end));
    }
  }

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

final _severalWords = RegExp(r'\S\s+\S|\n');

final _lines = RegExp(r'\n[^]');

/// Enter, with the words the keyboard corrects at it.
final _enter = RegExp(r'^[^\n]*\n$');
