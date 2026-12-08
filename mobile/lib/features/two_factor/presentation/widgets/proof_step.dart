import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/network/connectivity_provider.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/context_extensions.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_text_field.dart';
import '../../../../core/widgets/code_boxes.dart';
import '../../../../core/widgets/form_page.dart';
import '../../../../core/widgets/form_submit.dart';
import '../../../../core/widgets/notice.dart';
import '../../../../core/widgets/text_link.dart';
import '../../../../l10n/l10n.dart';
import '../../../auth/domain/auth_failure.dart';
import '../../../auth/presentation/auth_error_message.dart';

const _codeLength = 6;

class Proof {
  const Proof({required this.password, this.code, this.recoveryCode});

  final String password;
  final String? code;
  final String? recoveryCode;
}

class ProofStep extends ConsumerStatefulWidget {
  const ProofStep({
    super.key,
    required this.title,
    required this.text,
    required this.needsCode,
    required this.allowsRecovery,
    required this.actionLabel,
    required this.busyLabel,
    required this.onSubmit,
    this.isDanger = false,
  });

  final String title;

  final String text;
  final bool needsCode;
  final bool allowsRecovery;
  final String actionLabel;
  final String busyLabel;

  final bool isDanger;

  /// Throws an AuthFailure when something is wrong.
  final Future<void> Function(Proof proof) onSubmit;

  @override
  ConsumerState<ProofStep> createState() => _ProofStepState();
}

class _ProofStepState extends ConsumerState<ProofStep> with FormSubmit {
  final _password = TextEditingController();
  final _code = TextEditingController();
  final _recoveryCode = TextEditingController();
  final _passwordFocus = FocusNode();
  final _codeFocus = FocusNode();
  final _recoveryFocus = FocusNode();
  bool _isRecovery = false;

  @override
  void initState() {
    super.initState();
    for (final controller in [_password, _code, _recoveryCode]) {
      controller.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _password.dispose();
    _code.dispose();
    _recoveryCode.dispose();
    _passwordFocus.dispose();
    _codeFocus.dispose();
    _recoveryFocus.dispose();
    super.dispose();
  }

  bool get _hasCode =>
      !widget.needsCode ||
      (_isRecovery
          ? _recoveryCode.text.trim().isNotEmpty
          : _code.text.length == _codeLength);

  bool _canSubmit(bool isOnline) =>
      isOnline && !isSubmitting() && _password.text.isNotEmpty && _hasCode;

  Future<void> _submit() => submit(
    () => widget.onSubmit(
      Proof(
        password: _password.text,
        code: widget.needsCode && !_isRecovery ? _code.text : null,
        recoveryCode: widget.needsCode && _isRecovery
            ? _recoveryCode.text.trim()
            : null,
      ),
    ),
    onFailure: _failed,
  );

  void _failed(Object error) {
    final message = authErrorMessageOf(error, context.l10n);
    switch (error) {
      case WrongCurrentPasswordFailure():
        _password.clear();
        showError(message.text, field: AuthField.password);
        _passwordFocus.requestFocus();
      case InvalidTwoFactorCodeFailure() || InvalidRecoveryCodeFailure():
        _code.clear();
        _recoveryCode.clear();
        showError(message.text);
        (_isRecovery ? _recoveryFocus : _codeFocus).requestFocus();
      case TwoFactorLockedFailure():
        _code.clear();
        _recoveryCode.clear();
        showError(message.text);
      default:
        showError(message.text);
    }
  }

  void _switchCode() {
    checkFields(const []);
    setState(() => _isRecovery = !_isRecovery);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final density = context.density;
    final isOnline = ref.watch(isOnlineProvider);
    return PopScope(
      canPop: !isSubmitting(),
      child: FormPage(
        title: widget.title,
        bottomBar: AppButton(
          label: widget.actionLabel,
          busyLabel: widget.busyLabel,
          isBusy: isSubmitting(),
          kind: widget.isDanger ? AppButtonKind.danger : AppButtonKind.primary,
          hasShadow: true,
          onPressed: _canSubmit(isOnline) ? _submit : null,
        ),
        children: [
          if (widget.isDanger)
            Notice(text: widget.text, kind: NoticeKind.danger)
          else
            Text(
              widget.text,
              style: AppTypography.secondary.copyWith(
                color: context.anchor.appMuted,
              ),
            ),
          SizedBox(height: density.space24),
          FormNotices(
            errorMessage: errorMessage,
            offlineText: l10n.twoFactorOffline,
          ),
          AppTextField(
            controller: _password,
            focusNode: _passwordFocus,
            label: l10n.fieldPassword,
            isPassword: true,
            autofocus: true,
            enabled: isOnline,
            error: errorOf(AuthField.password),
            autofillHints: const [AutofillHints.password],
            textInputAction: widget.needsCode
                ? TextInputAction.next
                : TextInputAction.done,
            onChanged: (_) => clearError(AuthField.password),
            onSubmitted: (_) {
              if (widget.needsCode) {
                (_isRecovery ? _recoveryFocus : _codeFocus).requestFocus();
              } else if (_canSubmit(isOnline)) {
                _submit();
              }
            },
          ),
          if (widget.needsCode) ...[
            SizedBox(height: density.space16),
            if (_isRecovery)
              AppTextField(
                key: const ValueKey('recovery'),
                controller: _recoveryCode,
                focusNode: _recoveryFocus,
                label: l10n.fieldRecoveryCode,
                hint: l10n.authRecoveryCodeHint,
                enabled: isOnline,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (_canSubmit(isOnline)) _submit();
                },
              )
            else ...[
              // Lined up with the password field's label above it.
              Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, density.space8),
                child: Text(
                  l10n.authTwoFactorCodeLabel,
                  style: AppTypography.secondary.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.anchor.appText,
                  ),
                ),
              ),
              CodeBoxes(
                key: const ValueKey('code'),
                controller: _code,
                focusNode: _codeFocus,
                semanticLabel: l10n.authTwoFactorCodeLabel,
                enabled: isOnline,
                hasError: errorMessage != null,
                onSubmitted: (_) {
                  if (_canSubmit(isOnline)) _submit();
                },
              ),
            ],
            if (widget.allowsRecovery)
              TextLink(
                label: _isRecovery
                    ? l10n.authUseAuthenticatorCode
                    : l10n.authUseRecoveryCode,
                onTap: isSubmitting() ? null : _switchCode,
              ),
          ],
        ],
      ),
    );
  }
}
