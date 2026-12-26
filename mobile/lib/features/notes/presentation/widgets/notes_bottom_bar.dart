import 'dart:ui' show lerpDouble;

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/motion/springs.dart';
import '../../../../core/text_menu/text_menu_builder.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/context_extensions.dart';
import '../../../../core/theme/tokens/anchor_tokens.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_text_magnifier.dart';
import '../../../../core/widgets/frosted_glass.dart';
import '../../../../core/widgets/pressable.dart';
import '../../../../l10n/l10n.dart';

class NotesBottomBar extends StatefulWidget {
  const NotesBottomBar({
    super.key,
    required this.placeholder,
    required this.compact,
    required this.searching,
    required this.query,
    required this.onStartSearch,
    required this.onQuery,
    required this.onCancel,
    this.onNewNote,
    this.newNoteKey,
  });

  final String placeholder;
  final bool compact;
  final bool searching;
  final String query;
  final VoidCallback onStartSearch;
  final ValueChanged<String> onQuery;
  final VoidCallback onCancel;

  /// Null hides New note.
  final VoidCallback? onNewNote;

  final GlobalKey? newNoteKey;

  @override
  State<NotesBottomBar> createState() => _NotesBottomBarState();
}

class _NotesBottomBarState extends State<NotesBottomBar> {
  late final TextEditingController _text = TextEditingController(
    text: widget.query,
  );
  final FocusNode _focus = FocusNode();

  @override
  void didUpdateWidget(NotesBottomBar old) {
    super.didUpdateWidget(old);
    if (widget.searching && !old.searching) {
      _text.text = widget.query;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _focus.requestFocus(),
      );
    }
    if (!widget.searching && old.searching) {
      _text.clear();
      _focus.unfocus();
    }
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.anchor;
    final control = context.density.control;
    final compact = widget.compact && !widget.searching;
    final duration = context.motion(Spring.snappy.duration);
    Widget search(double full) => Pressable(
      style: PressStyle.button,
      onTap: widget.searching ? null : widget.onStartSearch,
      isButton: !widget.searching,
      semanticLabel: widget.searching ? null : widget.placeholder,
      child: FrostedGlass(
        child: SizedBox(
          height: control,
          child: LayoutBuilder(
            builder: (context, box) {
              final open = full <= control
                  ? 1.0
                  : ((box.maxWidth - control) / (full - control)).clamp(
                      0.0,
                      1.0,
                    );
              return ClipRect(
                child: OverflowBox(
                  alignment: AlignmentDirectional.centerStart,
                  minWidth: full,
                  maxWidth: full,
                  child: Row(
                    children: [
                      SizedBox(
                        width: lerpDouble(
                          (control - AnchorTokens.sizeIconMedium) / 2,
                          16,
                          open,
                        ),
                      ),
                      Icon(
                        LucideIcons.search,
                        size: AnchorTokens.sizeIconMedium,
                        color: colors.appText,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Opacity(
                          opacity: const Interval(0.4, 1).transform(open),
                          child: widget.searching
                              ? TextField(
                                  controller: _text,
                                  focusNode: _focus,
                                  contextMenuBuilder: textMenuBuilder,
                                  magnifierConfiguration:
                                      AppTextMagnifier.configuration,
                                  onChanged: widget.onQuery,
                                  textInputAction: TextInputAction.search,
                                  onSubmitted: (_) => _focus.unfocus(),
                                  style: AppTypography.row.copyWith(
                                    color: colors.appText,
                                  ),
                                  cursorColor: colors.accentStrong,
                                  decoration: InputDecoration(
                                    hintText: widget.placeholder,
                                  ),
                                )
                              : ExcludeSemantics(
                                  child: Text(
                                    widget.placeholder,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.row.copyWith(
                                      color: colors.appMuted,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      if (widget.searching && widget.query.isNotEmpty)
                        BarButton(
                          icon: LucideIcons.circleX,
                          label: context.l10n.searchClear,
                          size: BarButtonSize.medium,
                          color: colors.appMuted,
                          onPressed: () {
                            _text.clear();
                            widget.onQuery('');
                          },
                        )
                      else
                        const SizedBox(width: 16),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, bar) {
        final full = _fieldWidth(context, bar.maxWidth);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: AnimatedContainer(
                duration: duration,
                curve: Spring.snappy.curve,
                width: compact ? control : full,
                child: search(full),
              ),
            ),
            if (widget.searching)
              Pressable(
                style: PressStyle.button,
                onTap: widget.onCancel,
                child: FrostedGlass(
                  child: Container(
                    height: control,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    child: Center(
                      child: Text(
                        context.l10n.commonCancel,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.visible,
                        style: AppTypography.row.copyWith(
                          fontWeight: FontWeight.w600,
                          color: colors.appText,
                        ),
                      ),
                    ),
                  ),
                ),
              )
            else if (widget.onNewNote != null)
              Pressable(
                style: PressStyle.bottomBar,
                onTap: widget.onNewNote,
                semanticLabel: context.l10n.noteNew,
                child: Container(
                  key: widget.newNoteKey,
                  width: control,
                  height: control,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: colors.appInverse,
                    boxShadow: colors.shadowFab,
                  ),
                  child: const NewNoteIcon(),
                ),
              ),
          ],
        );
      },
    );
  }

  double _cancelWidth(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(
        text: context.l10n.commonCancel,
        style: AppTypography.row.copyWith(fontWeight: FontWeight.w600),
      ),
      textScaler: MediaQuery.textScalerOf(context),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble() + 12 * 2;
    painter.dispose();
    return width;
  }

  double _fieldWidth(BuildContext context, double barWidth) {
    if (widget.searching) return barWidth - 6 - _cancelWidth(context);
    if (widget.onNewNote == null) return barWidth;
    return barWidth - 12 - context.density.control;
  }
}

class NewNoteIcon extends StatelessWidget {
  const NewNoteIcon({super.key});

  @override
  Widget build(BuildContext context) => Icon(
    LucideIcons.penLine,
    size: AnchorTokens.sizeIconLarge,
    color: context.anchor.appOnInverse,
  );
}
