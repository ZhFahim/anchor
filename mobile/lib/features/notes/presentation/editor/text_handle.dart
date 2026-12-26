import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/motion/springs.dart';
import '../../../../core/theme/context_extensions.dart';
import '../../../../core/theme/tokens/anchor_tokens.dart';

/// A handle over the text, as a text field on this platform draws it. Stands
/// where a [TextHandleAnchor] puts [link].
class TextHandle extends StatefulWidget {
  const TextHandle({
    super.key,
    required this.link,
    required this.type,
    required this.isVisible,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
    this.lineHeight = 0,
    this.onTap,
  });

  final LayerLink link;
  final TextSelectionHandleType type;
  final bool isVisible;

  /// Apple's handles are as tall as their line.
  final double lineHeight;

  /// Given where the finger is on the screen. False leaves the rest of the
  /// drag out.
  final bool Function(Offset finger) onDragStart;
  final ValueChanged<Offset> onDragUpdate;
  final VoidCallback onDragEnd;

  /// Null leaves a tap to the text underneath.
  final VoidCallback? onTap;

  static TextSelectionControls _controlsOf(BuildContext context) =>
      context.isCupertino
      ? cupertinoTextSelectionControls
      : materialTextSelectionControls;

  /// Where the handle is drawn, from the bottom of its line.
  static Rect rectOf(
    BuildContext context,
    TextSelectionHandleType type,
    double lineHeight,
  ) {
    final controls = _controlsOf(context);
    return -controls.getHandleAnchor(type, lineHeight) &
        controls.getHandleSize(lineHeight);
  }

  @override
  State<TextHandle> createState() => _TextHandleState();
}

class _TextHandleState extends State<TextHandle>
    with SingleTickerProviderStateMixin {
  static const double _touchSize = AnchorTokens.sizeTargetTouch;

  late final _shown = AnimationController(
    vsync: this,
    duration: Spring.snappy.duration,
    reverseDuration: AnchorTokens.motionDurationExit,
  )..addStatusListener(_onStatusChanged);
  late final _opacity = CurvedAnimation(
    parent: _shown,
    curve: const Interval(0, 0.4),
    reverseCurve: Curves.linear,
  );
  late final _growth = CurvedAnimation(
    parent: _shown,
    curve: Spring.snappy.curve,
    reverseCurve: Curves.linear,
  );

  bool _isDragging = false;

  @override
  void didUpdateWidget(TextHandle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isVisible == oldWidget.isVisible) return;
    if (context.isMotionReduced) {
      _shown.value = widget.isVisible ? 1 : 0;
    } else {
      widget.isVisible ? _shown.forward() : _shown.reverse();
    }
  }

  void _onStatusChanged(AnimationStatus status) {
    if (status.isDismissed) setState(() {});
  }

  @override
  void dispose() {
    _opacity.dispose();
    _growth.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isVisible && _shown.isDismissed) return const SizedBox.shrink();
    final isCupertino = context.isCupertino;
    final handle = TextHandle.rectOf(context, widget.type, widget.lineHeight);
    final area = Rect.fromCenter(
      center: handle.center,
      width: math.max(_touchSize, handle.width),
      height: math.max(_touchSize, handle.height),
    );
    Widget child = _buildTouchArea(
      size: area.size,
      holdArea: isCupertino
          ? Offset.zero & area.size
          : handle.shift(-area.topLeft),
      handle: TextHandle._controlsOf(
        context,
      ).buildHandle(context, widget.type, widget.lineHeight),
    );
    if (!isCupertino) {
      child = ScaleTransition(
        scale: _growth.drive(Tween(begin: 0.6, end: 1)),
        alignment: Alignment(
          -area.center.dx / (area.width / 2),
          -area.center.dy / (area.height / 2),
        ),
        child: child,
      );
    }
    return CompositedTransformFollower(
      link: widget.link,
      showWhenUnlinked: false,
      offset: area.topLeft,
      child: IgnorePointer(
        ignoring: !widget.isVisible,
        child: FadeTransition(opacity: _opacity, child: child),
      ),
    );
  }

  /// A drag may start anywhere around the handle. A tap beside it goes to the
  /// text or the checkbox underneath.
  Widget _buildTouchArea({
    required Size size,
    required Rect holdArea,
    required Widget handle,
  }) => ExcludeSemantics(
    child: TextFieldTapRegion(
      child: SizedBox.fromSize(
        size: size,
        child: RawGestureDetector(
          behavior: HitTestBehavior.translucent,
          gestures: {
            _HandleDragRecognizer:
                GestureRecognizerFactoryWithHandlers<_HandleDragRecognizer>(
                  _HandleDragRecognizer.new,
                  (recognizer) => recognizer
                    ..holdArea = holdArea
                    ..onStart = _startDrag
                    ..onUpdate = _updateDrag
                    ..onEnd = _endDrag,
                ),
          },
          child: Center(
            child: widget.onTap == null
                ? handle
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: widget.onTap,
                    child: handle,
                  ),
          ),
        ),
      ),
    ),
  );

  void _startDrag(DragStartDetails details) =>
      _isDragging = widget.onDragStart(details.globalPosition);

  void _updateDrag(DragUpdateDetails details) {
    if (_isDragging) widget.onDragUpdate(details.globalPosition);
  }

  void _endDrag(DragEndDetails details) {
    if (_isDragging) widget.onDragEnd();
    _isDragging = false;
  }
}

/// Starts sooner than a scroll does, or once the finger is held still in
/// [holdArea], before a long press in the text.
class _HandleDragRecognizer extends PanGestureRecognizer {
  _HandleDragRecognizer() {
    // A pan starts at twice this.
    gestureSettings = const DeviceGestureSettings(touchSlop: 2);
  }

  static const _holdTime = Duration(milliseconds: 300);

  Rect holdArea = Rect.zero;
  Timer? _hold;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    if (!holdArea.contains(event.localPosition)) return;
    _hold ??= Timer(_holdTime, () => resolve(GestureDisposition.accepted));
  }

  @override
  void didStopTrackingLastPointer(int pointer) {
    _cancelHold();
    super.didStopTrackingLastPointer(pointer);
  }

  @override
  void dispose() {
    _cancelHold();
    super.dispose();
  }

  void _cancelHold() {
    _hold?.cancel();
    _hold = null;
  }
}

/// Marks where the handle with [link] goes. Lays over the text.
class TextHandleAnchor extends LeafRenderObjectWidget {
  const TextHandleAnchor({
    super.key,
    required this.link,
    required this.tip,
    required this.repaint,
  });

  final LayerLink link;

  /// The bottom of the line at the handle's place, in global coordinates; null
  /// while there is none.
  final Offset? Function() tip;

  /// Fires when the text or the place may have moved.
  final Listenable repaint;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderTextHandleAnchor(link: link, tip: tip, repaint: repaint);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderTextHandleAnchor renderObject,
  ) => renderObject
    ..tip = tip
    ..repaint = repaint
    ..markNeedsPaint();
}

class RenderTextHandleAnchor extends RenderBox {
  RenderTextHandleAnchor({
    required this.link,
    required this.tip,
    required Listenable repaint,
  }) : _repaint = repaint;

  final LayerLink link;
  Offset? Function() tip;

  final _leader = LayerHandle<LeaderLayer>();

  Listenable _repaint;
  set repaint(Listenable value) {
    if (value == _repaint) return;
    if (attached) _repaint.removeListener(markNeedsPaint);
    _repaint = value;
    if (attached) _repaint.addListener(markNeedsPaint);
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  @override
  bool get isRepaintBoundary => true;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _repaint.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _repaint.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final tip = this.tip();
    if (tip == null) return;
    final leader = _leader.layer ??= LeaderLayer(link: link);
    context.addLayer(leader..offset = offset + globalToLocal(tip));
  }

  @override
  void dispose() {
    _leader.layer = null;
    super.dispose();
  }
}
