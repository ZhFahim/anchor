import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../../../core/theme/tokens/anchor_tokens.dart';
import 'edge_scroller.dart';
import 'editor_geometry.dart';

/// A finger dragging a place in the text: the caret or an end of the
/// selection. The note scrolls while the finger is held at an edge.
class TextHandleDrag {
  TextHandleDrag({
    required EditorGeometry geometry,
    required TickerProvider vsync,
    required Rect? Function() place,
    required ValueChanged<TextPosition> onMove,
  }) : _geometry = geometry,
       _place = place,
       _onMove = onMove {
    _scroller = EdgeScroller(
      scrollController: geometry.scrollController,
      visibleArea: geometry.visibleArea,
      vsync: vsync,
      topEdge: AnchorTokens.space16,
      bottomEdge: AnchorTokens.space16,
      onScroll: _move,
    );
  }

  final EditorGeometry _geometry;

  /// The caret where the place is now.
  final Rect? Function() _place;

  final ValueChanged<TextPosition> _onMove;

  /// How far past its line the drag goes before the place changes lines.
  static const double _lineSlop = AnchorTokens.space4;

  /// Room Quill keeps under the caret before it scrolls by itself.
  static const double _bottomRoom = AnchorTokens.space12;

  late final EdgeScroller _scroller;

  final ValueNotifier<MagnifierInfo> magnified = ValueNotifier(
    MagnifierInfo.empty,
  );

  Offset? _finger;
  Offset _fingerToPlace = Offset.zero;

  bool get isActive => _finger != null;

  /// The place keeps its distance from the finger, which holds its handle, or
  /// goes [underFinger]. False when the place is not on the screen yet.
  bool start(Offset finger, {bool underFinger = false}) {
    final place = _place();
    if (place == null) return false;
    _finger = finger;
    _fingerToPlace = underFinger ? Offset.zero : place.center - finger;
    _move();
    return true;
  }

  void update(Offset finger) {
    if (!isActive) return;
    _finger = finger;
    _move();
  }

  void stop() {
    _finger = null;
    _scroller.stop();
  }

  void dispose() {
    _scroller.dispose();
    magnified.dispose();
  }

  void _move() {
    final finger = _finger;
    final editor = _geometry.editor;
    final place = _place();
    if (finger == null || editor == null || place == null) return;
    final area = _geometry.visibleArea();
    final target = finger + _fingerToPlace;
    final top = area.top + place.height / 2;
    final bottom = area.bottom - _bottomRoom - place.height / 2;
    final y = clampDouble(target.dy, top, math.max(top, bottom));
    final isOnLine =
        (y - place.center.dy).abs() <= place.height / 2 + _lineSlop;
    final position = _positionAt(
      editor,
      Offset(target.dx, isOnLine ? place.center.dy : y),
    );
    if (position != null) _onMove(position);
    _magnify(editor, Offset(target.dx, finger.dy), _place() ?? place);
    // The finger is below the place and can't leave the screen, so near its
    // bottom the finger counts too.
    final reach = finger.dy - _geometry.screenHeight() + area.bottom;
    _scroller.follow(math.max(target.dy, reach));
  }

  /// Over folded items the place stays on the line above them.
  TextPosition? _positionAt(RenderEditor editor, Offset point) {
    final position = editor.getPositionForOffset(point);
    final visible = _geometry.visibleOffset(position.offset);
    if (visible == null || visible == position.offset) {
      return visible == null ? null : position;
    }
    final row = editor.getLocalRectForCaret(TextPosition(offset: visible));
    return editor.getPositionForOffset(
      Offset(point.dx, editor.localToGlobal(row.center).dy),
    );
  }

  void _magnify(RenderEditor editor, Offset finger, Rect place) {
    final area = _geometry.visibleArea();
    double edge(double x) {
      final end = editor.getPositionForOffset(Offset(x, place.center.dy));
      return editor.localToGlobal(editor.getLocalRectForCaret(end).center).dx;
    }

    magnified.value = MagnifierInfo(
      globalGesturePosition: finger,
      caretRect: place,
      fieldBounds: area,
      currentLineBoundaries: Rect.fromLTRB(
        edge(area.left),
        place.top,
        edge(area.right),
        place.bottom,
      ),
    );
  }
}
