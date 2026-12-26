import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// iOS's own magnifier, while a finger drags a caret or an end of the
/// selection. Before iOS 17 apps can't use it, and [fallback] shows instead.
class SystemMagnifier extends StatefulWidget {
  const SystemMagnifier({
    super.key,
    required this.info,
    required this.fallback,
  });

  final ValueListenable<MagnifierInfo> info;
  final Widget fallback;

  @override
  State<SystemMagnifier> createState() => _SystemMagnifierState();
}

class _SystemMagnifierState extends State<SystemMagnifier> {
  static const _channel = OptionalMethodChannel('anchor/magnifier');

  bool _needsFallback = false;

  @override
  void initState() {
    super.initState();
    widget.info.addListener(_move);
    unawaited(_move());
  }

  @override
  void didUpdateWidget(SystemMagnifier oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.info == oldWidget.info) return;
    oldWidget.info.removeListener(_move);
    widget.info.addListener(_move);
    unawaited(_move());
  }

  @override
  void dispose() {
    widget.info.removeListener(_move);
    unawaited(_channel.invokeMethod<void>('hide'));
    super.dispose();
  }

  Future<void> _move() async {
    final info = widget.info.value;
    final line = info.currentLineBoundaries;
    final caret = info.caretRect;
    final isShown = await _channel.invokeMethod<bool>('move', {
      'x': clampDouble(info.globalGesturePosition.dx, line.left, line.right),
      'caretLeft': caret.left,
      'caretTop': caret.top,
      'caretWidth': caret.width,
      'caretHeight': caret.height,
    });
    final needsFallback = isShown != true;
    if (!mounted || needsFallback == _needsFallback) return;
    setState(() => _needsFallback = needsFallback);
  }

  @override
  Widget build(BuildContext context) =>
      _needsFallback ? widget.fallback : const SizedBox.shrink();
}
