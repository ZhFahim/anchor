import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../../../core/motion/haptics.dart';
import 'editor_geometry.dart';
import 'text_handle_drag.dart';

/// Drags the caret: by the handle Android shows under it after a tap in text,
/// or with the long press iOS has instead.
class CaretHandleController extends ChangeNotifier {
  CaretHandleController({
    required QuillController controller,
    required EditorGeometry geometry,
    required TickerProvider vsync,
    required this.onDragStart,
    required this.onTap,
  }) : _controller = controller,
       _geometry = geometry {
    drag = TextHandleDrag(
      geometry: geometry,
      vsync: vsync,
      place: () => geometry.caretAt(_caret),
      onMove: _moveTo,
    );
  }

  final QuillController _controller;
  final EditorGeometry _geometry;

  final VoidCallback onDragStart;

  final VoidCallback onTap;

  static const Duration idleTime = Duration(seconds: 4);

  final LayerLink link = LayerLink();

  late final TextHandleDrag drag;

  Timer? _idle;
  bool _isShown = false;
  bool _isInView = true;

  TextPosition get _caret => _controller.selection.extent;

  bool get isVisible => _isShown && (drag.isActive || _isInView);

  /// In global coordinates; null while there is no caret to point at.
  Offset? get tip {
    final editor = _geometry.editor;
    final caret = _geometry.caretAt(_caret);
    if (editor == null || caret == null) return null;
    final bottom = editor.localToGlobal(
      editor.getEndpointsForSelection(_controller.selection).first.point,
    );
    return Offset(caret.center.dx, bottom.dy);
  }

  void show() {
    if (!_controller.selection.isCollapsed || _controller.document.length < 2) {
      return hide();
    }
    _isShown = true;
    _isInView = _geometry.isInView(_caret);
    _startIdle();
    notifyListeners();
  }

  void hide() {
    if (!_isShown && !drag.isActive) return;
    _isShown = false;
    _idle?.cancel();
    drag.stop();
    notifyListeners();
  }

  void tap() {
    if (!isVisible) return;
    _startIdle();
    onTap();
  }

  bool startDrag(Offset finger) {
    if (drag.isActive || !isVisible || !drag.start(finger)) return false;
    _idle?.cancel();
    onDragStart();
    notifyListeners();
    return true;
  }

  /// The caret follows the finger until [endDrag], without a handle.
  void startLongPress(Offset finger) {
    if (drag.isActive || !drag.start(finger, underFinger: true)) return;
    onDragStart();
    notifyListeners();
  }

  void endDrag() {
    if (!drag.isActive) return;
    drag.stop();
    _isInView = _geometry.isInView(_caret);
    if (_isShown) _startIdle();
    notifyListeners();
  }

  void _moveTo(TextPosition position) {
    final selection = TextSelection.fromPosition(position);
    final current = _controller.selection;
    if (selection == current) return;
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        selection.baseOffset != current.baseOffset) {
      Haptics.selection();
    }
    _controller.updateSelection(selection, ChangeSource.local);
  }

  /// Call after each change of the selection.
  void selectionChanged(TextSelection from, TextSelection to) {
    if (drag.isActive && to.isCollapsed) return;
    if (from.baseOffset != to.baseOffset ||
        from.extentOffset != to.extentOffset) {
      hide();
    }
  }

  /// Call once the text or the visible area is laid out in a new place.
  void refresh() {
    if (!_isShown || drag.isActive) return;
    final isInView = _geometry.isInView(_caret);
    if (isInView == _isInView) return;
    _isInView = isInView;
    notifyListeners();
  }

  void _startIdle() {
    _idle?.cancel();
    _idle = Timer(idleTime, hide);
  }

  @override
  void dispose() {
    _idle?.cancel();
    drag.dispose();
    super.dispose();
  }
}
