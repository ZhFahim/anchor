import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';

import 'caret_handle_controller.dart';

/// A long press in the text selects words, except on iOS in a note being
/// edited, where it moves the caret. True leaves out what Quill does.
class EditorLongPress {
  EditorLongPress({
    required QuillController controller,
    required RenderEditor? Function() editor,
    required CaretHandleController caret,
  }) : _controller = controller,
       _editor = editor,
       _caret = caret;

  final QuillController _controller;
  final RenderEditor? Function() _editor;
  final CaretHandleController _caret;

  bool _isOnWords = false;

  static bool get _isApple => defaultTargetPlatform == TargetPlatform.iOS;

  bool start(
    LongPressStartDetails details,
    TextPosition Function(Offset offset) getPosition, {
    required bool isEditing,
  }) {
    _isOnWords = !_isApple || !isEditing;
    final editor = _editor();
    // Quill selects the word itself everywhere but on iOS.
    if (editor == null || !_isApple) return false;
    if (!_isOnWords) {
      editor.selectPositionAt(
        from: details.globalPosition,
        cause: SelectionChangedCause.longPress,
      );
      _caret.startLongPress(details.globalPosition);
      return true;
    }
    editor.onSelectionChanged(
      editor.selectWordAtPosition(getPosition(details.globalPosition)),
      SelectionChangedCause.longPress,
    );
    return true;
  }

  bool move(
    LongPressMoveUpdateDetails details,
    TextPosition Function(Offset offset) getPosition,
  ) {
    if (!_isOnWords) {
      _caret.drag.update(details.globalPosition);
      return true;
    }
    final editor = _editor();
    if (editor == null) return false;
    final pressed = editor.selectWordAtPosition(
      getPosition(details.globalPosition - details.offsetFromOrigin),
    );
    final underFinger = editor.selectWordAtPosition(
      getPosition(details.globalPosition),
    );
    final selection = underFinger.start < pressed.start
        ? TextSelection(
            baseOffset: pressed.end,
            extentOffset: underFinger.start,
          )
        : TextSelection(
            baseOffset: pressed.start,
            extentOffset: underFinger.end,
          );
    if (selection != _controller.selection) {
      editor.onSelectionChanged(selection, SelectionChangedCause.longPress);
    }
    return true;
  }

  bool end(
    LongPressEndDetails details,
    TextPosition Function(Offset offset) getPosition,
  ) {
    if (!_isOnWords) _caret.endDrag();
    return false;
  }
}
