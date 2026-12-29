import 'package:flutter_quill/flutter_quill.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/tokens/anchor_tokens.dart';
import '../../../../l10n/l10n.dart';
import 'editor_palette.dart';

class UnknownEmbedBuilder extends EmbedBuilder {
  const UnknownEmbedBuilder({required this.palette});

  final EditorPalette palette;

  @override
  String get key => 'unknown';

  @override
  bool get expanded => false;

  @override
  WidgetSpan buildWidgetSpan(Widget widget) =>
      WidgetSpan(alignment: PlaceholderAlignment.middle, child: widget);

  @override
  Widget build(BuildContext context, EmbedContext embedContext) {
    final l10n = context.l10n;
    final label = switch (embedContext.node.value.type) {
      'image' => l10n.editorEmbedPicture,
      'video' => l10n.editorEmbedVideo,
      _ => l10n.editorEmbedUnsupported,
    };
    final size = embedContext.textStyle.fontSize;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border.all(color: palette.border.withValues(alpha: 0.7)),
        borderRadius: BorderRadius.circular(4), // off-scale: as inline code
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AnchorTokens.space6,
          vertical: 1, // off-scale: hairline
        ),
        child: Text(
          label,
          // Flutter scales the whole chip with the text around it.
          textScaler: TextScaler.noScaling,
          style: embedContext.textStyle.copyWith(
            color: palette.muted,
            fontSize: size == null ? null : size * 0.88,
            height: 1.2, // off-scale: the label stays inside the text's line
            fontWeight: FontWeight.w400,
            fontStyle: FontStyle.normal,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );
  }
}
