import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';
// Tells Quill which end to keep in view; it scrolls to the start otherwise.
// ignore: implementation_imports
import 'package:flutter_quill/src/editor/widgets/text/text_selection.dart'
    show DragTextSelection;

import '../../../../core/motion/haptics.dart';
import 'editor_geometry.dart';
import 'text_handle_drag.dart';

enum SelectionEdge { start, end }

/// The handles at the two ends of the selection. The ends can cross on iOS, and
/// at least one character stays selected on Android.
class SelectionHandlesController extends ChangeNotifier {
  SelectionHandlesController({
    required QuillController controller,
    required EditorGeometry geometry,
    required TickerProvider vsync,
    required this.onDragStart,
    required this.onDragEnd,
    required this.onTap,
  }) : _controller = controller,
       _geometry = geometry {
    drag = TextHandleDrag(
      geometry: geometry,
      vsync: vsync,
      place: () => geometry.caretAt(_positionOf(_dragged)),
      onMove: _moveTo,
    );
  }

  final QuillController _controller;
  final EditorGeometry _geometry;

  final VoidCallback onDragStart;

  /// The finger was lifted; not called when something else ends the drag.
  final VoidCallback onDragEnd;

  final VoidCallback onTap;

  final _links = {for (final edge in SelectionEdge.values) edge: LayerLink()};

  late final TextHandleDrag drag;

  bool _isShown = false;
  Set<SelectionEdge> _inView = const {};
  SelectionEdge _dragged = SelectionEdge.end;

  /// Where the end that isn't dragged stays.
  int _anchor = 0;
  bool _isMoving = false;

  static bool get _isApple => defaultTargetPlatform == TargetPlatform.iOS;

  LayerLink linkOf(SelectionEdge edge) => _links[edge]!;

  bool isVisible(SelectionEdge edge) =>
      _isShown &&
      (_inView.contains(edge) || (drag.isActive && _dragged == edge));

  /// The bottom of the line at [edge], in global coordinates; null while
  /// nothing is selected.
  Offset? tipOf(SelectionEdge edge) {
    final editor = _geometry.editor;
    final selection = _controller.selection;
    if (editor == null || selection.isCollapsed) return null;
    final point = editor.getEndpointsForSelection(selection)[edge.index].point;
    return editor.localToGlobal(
      Offset(clampDouble(point.dx, 0, editor.size.width), point.dy),
    );
  }

  double lineHeightOf(SelectionEdge edge) =>
      _geometry.editor?.preferredLineHeight(_positionOf(edge)) ?? 0;

  /// At the end of a wrapped line, the selection ends there and not at the
  /// start of the next one.
  TextPosition _positionOf(SelectionEdge edge) => switch (edge) {
    SelectionEdge.start => TextPosition(offset: _controller.selection.start),
    SelectionEdge.end => TextPosition(
      offset: _controller.selection.end,
      affinity: TextAffinity.upstream,
    ),
  };

  /// Call after each change of the selection or the focus.
  void update({required bool hasFocus}) {
    final wasShown = _isShown;
    _isShown = hasFocus && !_controller.selection.isCollapsed;
    if (!_isShown && !wasShown) return;
    if (!_isMoving) drag.stop();
    _inView = _edgesInView();
    notifyListeners();
  }

  /// Call once the text or the visible area is laid out in a new place.
  void refresh() {
    if (!_isShown) return;
    final inView = _edgesInView();
    if (setEquals(inView, _inView)) return;
    _inView = inView;
    notifyListeners();
  }

  Set<SelectionEdge> _edgesInView() => {
    if (_isShown)
      for (final edge in SelectionEdge.values)
        if (_geometry.isInView(_positionOf(edge))) edge,
  };

  bool startDrag(Offset finger, SelectionEdge edge) {
    if (drag.isActive || !isVisible(edge)) return false;
    final selection = _controller.selection;
    _dragged = edge;
    _anchor = switch (edge) {
      SelectionEdge.start => selection.end,
      SelectionEdge.end => selection.start,
    };
    if (!drag.start(finger)) return false;
    onDragStart();
    notifyListeners();
    return true;
  }

  void endDrag() {
    if (!drag.isActive) return;
    drag.stop();
    _inView = _edgesInView();
    notifyListeners();
    onDragEnd();
  }

  void _moveTo(TextPosition position) {
    final offset = _isApple
        ? position.offset
        : _keepingCharacter(position.offset);
    if (offset == _anchor || offset == _positionOf(_dragged).offset) return;
    _dragged = offset < _anchor ? SelectionEdge.start : SelectionEdge.end;
    if (!_isApple) Haptics.selection();
    _isMoving = true;
    _controller.updateSelection(
      DragTextSelection(
        baseOffset: math.min(offset, _anchor),
        extentOffset: math.max(offset, _anchor),
        first: _dragged == SelectionEdge.start,
      ),
      ChangeSource.local,
    );
    _isMoving = false;
  }

  /// [offset], or the nearest one that leaves a character next to the other
  /// end.
  int _keepingCharacter(int offset) {
    final document = _controller.document;
    if (_dragged == SelectionEdge.start) {
      if (offset < _anchor) return offset;
      final last = document.queryChild(_anchor - 1);
      final text = last.node!.toPlainText().substring(0, last.offset + 1);
      return _anchor - text.characters.last.length;
    }
    if (offset > _anchor) return offset;
    final first = document.queryChild(_anchor);
    final text = first.node!.toPlainText().substring(first.offset);
    return _anchor + text.characters.first.length;
  }

  @override
  void dispose() {
    drag.dispose();
    super.dispose();
  }
}
