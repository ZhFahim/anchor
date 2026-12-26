import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// Scrolls the note while a drag is held at an edge of the visible text,
/// faster the further out it is.
class EdgeScroller {
  EdgeScroller({
    required ScrollController Function() scrollController,
    required Rect Function() visibleArea,
    required TickerProvider vsync,
    required this.topEdge,
    required this.bottomEdge,
    required this.onScroll,
  }) : _scrollController = scrollController,
       _visibleArea = visibleArea {
    _ticker = vsync.createTicker(_tick);
  }

  final ScrollController Function() _scrollController;

  /// In global coordinates.
  final Rect Function() _visibleArea;

  /// How far inside the visible area scrolling starts.
  final double topEdge;
  final double bottomEdge;

  final VoidCallback onScroll;

  static const double _speedPerDistance = 0.25;
  static const double _maxSpeed = 14; // off-scale: per frame

  late final Ticker _ticker;
  double? _y;
  Duration? _lastTick;

  /// [y] is where the drag is, in global coordinates.
  void follow(double y) {
    _y = y;
    if (_speedAt(y) == 0 || _ticker.isActive) return;
    _lastTick = null;
    _ticker.start();
  }

  void stop() {
    _y = null;
    if (_ticker.isActive) _ticker.stop();
  }

  void dispose() => _ticker.dispose();

  /// Pixels per frame at 60 a second; up is negative.
  double _speedAt(double y) {
    final area = _visibleArea();
    final top = area.top + topEdge;
    final bottom = area.bottom - bottomEdge;
    final speed = y < top
        ? (y - top) * _speedPerDistance
        : y > bottom
        ? (y - bottom) * _speedPerDistance
        : 0.0;
    return speed.clamp(-_maxSpeed, _maxSpeed);
  }

  void _tick(Duration elapsed) {
    final y = _y;
    final scroll = _scrollController();
    final speed = y == null ? 0.0 : _speedAt(y);
    if (speed == 0 || !scroll.hasClients) return _ticker.stop();
    final frames = _lastTick == null
        ? 1.0
        : (elapsed - _lastTick!).inMicroseconds / (1e6 / 60);
    _lastTick = elapsed;
    final position = scroll.position;
    final next = (position.pixels + speed * frames).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );
    if (next == position.pixels) return;
    position.jumpTo(next);
    onScroll();
  }
}
