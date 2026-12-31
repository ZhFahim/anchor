import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';
// ignore: implementation_imports
import 'package:flutter_quill/src/editor/widgets/text/text_block.dart'
    show RenderEditableTextBlock;
// ignore: implementation_imports
import 'package:flutter_quill/src/editor/widgets/text/text_line.dart'
    show RenderEditableTextLine;

/// Where the text of the note is on the screen, in global coordinates.
class EditorGeometry {
  const EditorGeometry({
    required RenderEditor? Function() editor,
    required this.visibleArea,
    required this.screenHeight,
    required this.scrollController,
    required this.visibleOffset,
  }) : _editor = editor;

  final RenderEditor? Function() _editor;

  /// The part of the page that no bar or keyboard covers.
  final Rect Function() visibleArea;

  final double Function() screenHeight;

  final ScrollController Function() scrollController;

  /// The nearest offset outside folded items, null when there is none.
  final int? Function(int offset) visibleOffset;

  RenderEditor? get editor {
    final editor = _editor();
    return editor != null && editor.attached ? editor : null;
  }

  bool get isFloatingCursorActive {
    RenderObject? line = editor?.firstChild;
    while (line is RenderEditableTextBlock) {
      line = line.firstChild;
    }
    return line is RenderEditableTextLine &&
        line.cursorCont.isFloatingCursorActive;
  }

  /// The caret at [position]; null until its line is laid out.
  Rect? caretAt(TextPosition position) {
    final editor = this.editor;
    if (editor == null) return null;
    final line = editor.childAtPosition(position).container;
    if (!line.containsOffset(position.offset)) return null;
    final local = editor.getLocalRectForCaret(position);
    return editor.localToGlobal(local.topLeft) & local.size;
  }

  bool isInView(TextPosition position) {
    final caret = caretAt(position);
    final area = visibleArea();
    return caret != null &&
        visibleOffset(position.offset) == position.offset &&
        caret.center.dy > area.top &&
        caret.center.dy < area.bottom;
  }
}
