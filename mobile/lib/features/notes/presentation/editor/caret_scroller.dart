import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/motion/springs.dart';

/// Scrolls the caret's line into view. Runs frame by frame: Quill's own scroll
/// to the caret cuts an animateTo short.
class CaretScroller {
  CaretScroller({
    required ScrollController Function() scrollController,
    required TickerProvider vsync,
  }) : _scrollController = scrollController {
    _scroll = AnimationController.unbounded(vsync: vsync)..addListener(_follow);
  }

  final ScrollController Function() _scrollController;

  late final AnimationController _scroll;
  double _target = 0;

  /// Scrolls until [caret] is above [y], both in global coordinates.
  void keepAbove(Rect caret, double y) {
    final scroll = _scrollController();
    if (!scroll.hasClients) return;
    final position = scroll.position;
    final overlap = caret.bottom - y;
    if (overlap < 0.5) return;
    final target = math.min(
      position.pixels + overlap,
      position.maxScrollExtent,
    );
    final isRunning = _scroll.isAnimating;
    if (isRunning && (target - _target).abs() < 0.5) return;
    final velocity = isRunning ? _scroll.velocity : 0.0;
    _target = target;
    _scroll.value = position.pixels;
    _scroll.springTo(target, spring: Spring.keyboard, velocity: velocity);
  }

  void _follow() {
    final scroll = _scrollController();
    if (!scroll.hasClients ||
        scroll.position.userScrollDirection != ScrollDirection.idle) {
      _scroll.stop();
      return;
    }
    scroll.position.jumpTo(_scroll.value);
  }

  void dispose() => _scroll.dispose();
}
