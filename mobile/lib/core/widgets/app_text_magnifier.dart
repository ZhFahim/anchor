import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoMagnifier;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../motion/springs.dart';
import '../platform/system_magnifier.dart';
import '../theme/context_extensions.dart';
import '../theme/tokens/anchor_tokens.dart';

/// The magnifier over text while a finger drags its caret. Goes in a [Stack] or
/// [Overlay] as large as the screen.
class AppTextMagnifier extends StatelessWidget {
  const AppTextMagnifier({super.key, required this.info});

  final ValueListenable<MagnifierInfo> info;

  static const Size _size = Size(100, 48); // off-scale: as large as Android's
  static const double _scale = 1.25;

  static const Size _appleSize = CupertinoMagnifier.kDefaultSize;
  static final double _appleLift =
      _appleSize.height / 2 - CupertinoMagnifier.kMagnifierAboveFocalPoint;

  static final configuration = TextMagnifierConfiguration(
    shouldDisplayHandlesInMagnifier: false,
    magnifierBuilder: (context, controller, info) =>
        AppTextMagnifier(info: info),
  );

  @override
  Widget build(BuildContext context) => context.isCupertino
      ? SystemMagnifier(info: info, fallback: _buildFollowingLens())
      : _buildFollowingLens();

  Widget _buildFollowingLens() => ValueListenableBuilder(
    valueListenable: info,
    builder: (context, info, _) {
      final caret = info.caretRect;
      final line = info.currentLineBoundaries;
      final focus = Offset(
        clampDouble(info.globalGesturePosition.dx, line.left, line.right),
        caret.center.dy,
      );
      final lift = context.isCupertino
          ? _appleLift
          : caret.height / 2 + AnchorTokens.space8 + _size.height / 2;
      return TweenAnimationBuilder<double>(
        tween: Tween(end: focus.dy - lift),
        duration: context.motion(AnchorTokens.motionDurationPress),
        curve: AnchorTokens.motionEaseStandard,
        builder: (context, y, _) =>
            _buildLens(context, Offset(focus.dx, y), focus),
      );
    },
  );

  Widget _buildLens(BuildContext context, Offset center, Offset focus) {
    final screen = MediaQuery.sizeOf(context);
    final size = context.isCupertino ? _appleSize : _size;
    final lens = MagnifierController.shiftWithinBounds(
      rect: Rect.fromCenter(
        center: center,
        width: size.width,
        height: size.height,
      ),
      bounds: Rect.fromLTRB(
        AnchorTokens.space8,
        0,
        screen.width - AnchorTokens.space8,
        screen.height,
      ),
    );
    final reach = size.width / 2 / _scale;
    final focusX = clampDouble(focus.dx, reach, screen.width - reach);
    final toFocus = Offset(focusX, focus.dy) - lens.center;
    final colors = context.anchor;
    final edge = BorderSide(color: colors.appText.withValues(alpha: 0.16));
    return Positioned.fromRect(
      rect: lens,
      child: IgnorePointer(
        child: context.isCupertino
            ? CupertinoMagnifier(
                magnificationScale: _scale,
                additionalFocalPointOffset: toFocus - Offset(0, _appleLift),
                borderSide: edge,
              )
            : RawMagnifier(
                size: _size,
                magnificationScale: _scale,
                focalPointOffset: toFocus,
                clipBehavior: Clip.hardEdge,
                decoration: MagnifierDecoration(
                  shape: StadiumBorder(side: edge),
                  shadows: colors.shadowGhost,
                ),
                child: ColoredBox(
                  color: colors.appText.withValues(alpha: 0.04),
                ),
              ),
      ),
    );
  }
}
