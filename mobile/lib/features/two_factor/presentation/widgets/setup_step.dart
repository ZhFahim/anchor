import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/motion/haptics.dart';
import '../../../../core/network/connectivity_provider.dart';
import '../../../../core/text_menu/text_menu_builder.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/context_extensions.dart';
import '../../../../core/theme/tokens/anchor_tokens.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/app_text_magnifier.dart';
import '../../../../core/widgets/code_boxes.dart';
import '../../../../core/widgets/form_page.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/grouped_list.dart';
import '../../../../core/widgets/notice.dart';
import '../../../../l10n/l10n.dart';
import '../../../auth/domain/auth_failure.dart';
import '../../../auth/presentation/auth_error_message.dart';
import '../../domain/two_factor.dart';

const _codeLength = 6;

class SetupStep extends ConsumerStatefulWidget {
  const SetupStep({
    super.key,
    required this.title,
    required this.text,
    required this.setup,
    required this.hasSession,
    required this.onTurnOn,
    this.loadFailed,
    this.onRetry,
    this.onFailure,
  });

  final String title;
  final String text;

  /// Null while it loads.
  final TotpSetup? setup;

  /// Turning it on then ends this person's other sessions.
  final bool hasSession;

  /// Throws an AuthFailure when the code is wrong.
  final Future<void> Function(String code) onTurnOn;
  final String? loadFailed;
  final VoidCallback? onRetry;

  /// Failures the flow handles itself, like a sign-in that ran out. Returns
  /// whether it did.
  final bool Function(Object error)? onFailure;

  @override
  ConsumerState<SetupStep> createState() => _SetupStepState();
}

class _SetupStepState extends ConsumerState<SetupStep> with FormSubmit {
  final _code = TextEditingController();
  final _codeFocus = FocusNode();

  @override
  void initState() {
    super.initState();
    _code.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }

  bool _canTurnOn(bool isOnline) =>
      isOnline &&
      !isSubmitting() &&
      widget.setup != null &&
      _code.text.length == _codeLength;

  Future<void> _turnOn() => submit(
    () => widget.onTurnOn(_code.text),
    onSuccess: Haptics.success,
    onFailure: (error) {
      if (widget.onFailure?.call(error) ?? false) return;
      final message = authErrorMessageOf(error, context.l10n);
      if (error is InvalidTwoFactorCodeFailure ||
          error is TwoFactorLockedFailure) {
        _code.clear();
      }
      showError(message.text);
      if (error is InvalidTwoFactorCodeFailure) _codeFocus.requestFocus();
    },
  );

  Future<void> _openApp(TotpSetup setup) async {
    var isOpen = false;
    try {
      isOpen = await launchUrl(
        Uri.parse(setup.otpauthUri),
        mode: LaunchMode.externalApplication,
      );
    } on PlatformException {
      isOpen = false;
    }
    if (!isOpen && mounted) {
      AppSnackbar.show(
        context,
        context.l10n.twoFactorNoApp,
        kind: SnackbarKind.error,
      );
    }
  }

  Future<void> _copyKey(TotpSetup setup) async {
    await Clipboard.setData(ClipboardData(text: setup.secret));
    if (!mounted) return;
    AppSnackbar.show(
      context,
      context.l10n.twoFactorKeyCopied,
      kind: SnackbarKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final density = context.density;
    final colors = context.anchor;
    final isOnline = ref.watch(isOnlineProvider);
    final setup = widget.setup;
    final muted = AppTypography.secondary.copyWith(color: colors.appMuted);
    final label = AppTypography.secondary.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.appText,
    );

    return PopScope(
      canPop: !isSubmitting(),
      child: FormPage(
        title: widget.title,
        bottomBar: widget.loadFailed == null
            ? AppButton(
                label: l10n.twoFactorTurnOn,
                busyLabel: l10n.twoFactorTurningOn,
                isBusy: isSubmitting(),
                hasShadow: true,
                onPressed: _canTurnOn(isOnline) ? _turnOn : null,
              )
            : null,
        children: [
          Text(widget.text, style: muted),
          SizedBox(height: density.space24),
          FormNotices(
            errorMessage: errorMessage,
            offlineText: l10n.twoFactorOffline,
          ),
          if (widget.loadFailed case final failed?)
            Notice(
              icon: LucideIcons.circleAlert,
              kind: NoticeKind.danger,
              text: failed,
              action: widget.onRetry == null
                  ? null
                  : AppButton(
                      label: l10n.commonTryAgain,
                      kind: AppButtonKind.secondary,
                      size: AppButtonSize.small,
                      isExpanded: false,
                      onPressed: widget.onRetry,
                    ),
            )
          else ...[
            Text(l10n.twoFactorAddToApp, style: label),
            SizedBox(height: density.space8),
            AppButton(
              label: l10n.twoFactorOpenApp,
              icon: LucideIcons.externalLink,
              kind: AppButtonKind.secondary,
              onPressed: setup == null ? null : () => _openApp(setup),
            ),
            SizedBox(height: density.space16),
            Text(l10n.twoFactorOrEnterKey, style: muted),
            SizedBox(height: density.space8),
            _KeyBox(
              secret: setup?.groupedSecret ?? '',
              onCopy: setup == null ? null : () => _copyKey(setup),
            ),
            SizedBox(height: density.space24),
            Text(l10n.twoFactorEnterCode, style: label),
            SizedBox(height: density.space8),
            CodeBoxes(
              controller: _code,
              focusNode: _codeFocus,
              semanticLabel: l10n.authTwoFactorCodeLabel,
              enabled: isOnline && setup != null,
              hasError: errorMessage != null,
              onChanged: (code) {
                if (code.length == _codeLength && _canTurnOn(isOnline)) {
                  _turnOn();
                }
              },
              onSubmitted: (_) {
                if (_canTurnOn(isOnline)) _turnOn();
              },
            ),
            if (widget.hasSession) ...[
              SizedBox(height: density.space16),
              Notice(
                icon: LucideIcons.info,
                text: l10n.twoFactorSignsOutOthers,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _KeyBox extends StatelessWidget {
  const _KeyBox({required this.secret, this.onCopy});

  final String secret;
  final VoidCallback? onCopy;

  @override
  Widget build(BuildContext context) {
    final colors = context.anchor;
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: GroupedList.fillOf(context),
        borderRadius: BorderRadius.circular(AnchorTokens.radius2xl),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: AnchorTokens.space16),
        child: Row(
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AnchorTokens.space12,
                ),
                child: SelectableText(
                  secret,
                  style: AppTypography.code.copyWith(color: colors.appText),
                  contextMenuBuilder: textMenuBuilder,
                  magnifierConfiguration: AppTextMagnifier.configuration,
                ),
              ),
            ),
            BarButton(
              icon: LucideIcons.copy,
              label: l10n.twoFactorCopyKey,
              color: colors.appMuted,
              size: BarButtonSize.medium,
              onPressed: onCopy,
            ),
          ],
        ),
      ),
    );
  }
}
