import 'package:material_ui/material_ui.dart';

import '../theme/app_typography.dart';
import '../theme/context_extensions.dart';
import '../theme/tokens/anchor_tokens.dart';
import 'expanded_hit_area.dart';
import 'pressable.dart';

class TextLink extends StatelessWidget {
  const TextLink({super.key, required this.label, this.onTap});

  final String label;

  /// Null shows it as unavailable.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.anchor;
    return ExpandedHitArea(
      padding: const EdgeInsets.symmetric(vertical: AnchorTokens.space12),
      child: Center(
        child: Pressable(
          style: PressStyle.plain,
          onTap: onTap,
          semanticLabel: label,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AnchorTokens.space4,
            ),
            child: Text(
              label,
              style: AppTypography.secondary.copyWith(
                fontWeight: FontWeight.w600,
                color: onTap == null ? colors.appMuted : colors.accentInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
