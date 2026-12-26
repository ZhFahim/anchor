import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/motion/haptics.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/context_extensions.dart';
import '../../../../core/theme/tokens/anchor_tokens.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_magnifier.dart';
import '../../../../core/widgets/button_row.dart';
import '../../../../core/widgets/check_circle.dart';
import '../../../../core/widgets/form_page.dart';
import '../../../../core/widgets/grouped_list.dart';
import '../../../../l10n/l10n.dart';

class RecoveryCodesStep extends StatefulWidget {
  const RecoveryCodesStep({
    super.key,
    required this.codes,
    required this.intro,
    required this.onDone,
  });

  final List<String> codes;
  final String intro;
  final VoidCallback onDone;

  @override
  State<RecoveryCodesStep> createState() => _RecoveryCodesStepState();
}

class _RecoveryCodesStepState extends State<RecoveryCodesStep> {
  bool _isSaved = false;

  String get _asText => widget.codes.join('\n');

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _asText));
    if (!mounted) return;
    AppSnackbar.show(
      context,
      context.l10n.twoFactorCodesCopied,
      kind: SnackbarKind.success,
    );
  }

  Future<void> _share() async {
    final l10n = context.l10n;
    await SharePlus.instance.share(
      ShareParams(
        subject: l10n.twoFactorCodesFileTitle,
        text: [
          l10n.twoFactorCodesFileTitle,
          l10n.twoFactorCodesFileHint,
          '',
          _asText,
        ].join('\n'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final density = context.density;
    final colors = context.anchor;
    final muted = AppTypography.secondary.copyWith(color: colors.appMuted);
    return PopScope(
      canPop: false,
      child: FormPage(
        title: l10n.twoFactorCodesTitle,
        showBack: false,
        bottomBar: AppButton(
          label: l10n.commonDone,
          hasShadow: true,
          onPressed: _isSaved ? widget.onDone : null,
        ),
        children: [
          Text.rich(
            TextSpan(
              style: muted,
              children: [
                TextSpan(text: '${widget.intro} '),
                TextSpan(
                  text: l10n.twoFactorCodesShownOnce,
                  style: muted.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.appText,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: density.space24),
          Semantics(
            label: l10n.twoFactorRecoveryCodes,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: GroupedList.fillOf(context),
                borderRadius: BorderRadius.circular(AnchorTokens.radius2xl),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AnchorTokens.space16),
                child: _CodeGrid(codes: widget.codes),
              ),
            ),
          ),
          SizedBox(height: density.space12),
          ButtonRow(
            spacing: AnchorTokens.space12,
            stackSpacing: AnchorTokens.space12,
            children: [
              AppButton(
                label: l10n.commonCopy,
                icon: LucideIcons.copy,
                kind: AppButtonKind.secondary,
                size: AppButtonSize.medium,
                onPressed: _copy,
              ),
              AppButton(
                label: l10n.twoFactorCodesShare,
                icon: LucideIcons.share2,
                kind: AppButtonKind.secondary,
                size: AppButtonSize.medium,
                onPressed: _share,
              ),
            ],
          ),
          SizedBox(height: density.space24),
          GroupedList(
            children: [
              GroupedListTile(
                leading: Semantics(
                  checked: _isSaved,
                  child: CheckCircle(value: _isSaved),
                ),
                label: l10n.twoFactorCodesSaved,
                onTap: () {
                  Haptics.selection();
                  setState(() => _isSaved = !_isSaved);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two columns of codes, read across.
class _CodeGrid extends StatelessWidget {
  const _CodeGrid({required this.codes});

  final List<String> codes;

  @override
  Widget build(BuildContext context) {
    final style = AppTypography.code.copyWith(color: context.anchor.appText);
    final rows = [
      for (var i = 0; i < codes.length; i += 2) codes.skip(i).take(2).toList(),
    ];
    return SelectionArea(
      magnifierConfiguration: AppTextMagnifier.configuration,
      child: Column(
        spacing: AnchorTokens.space12,
        children: [
          for (final row in rows)
            Row(
              children: [
                for (final code in row)
                  Expanded(child: Text(code, style: style)),
                if (row.length == 1) const Spacer(),
              ],
            ),
        ],
      ),
    );
  }
}
