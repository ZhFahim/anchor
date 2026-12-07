import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/motion/springs.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../l10n/l10n.dart';
import '../../auth/domain/auth_failure.dart';
import '../../auth/presentation/auth_controller.dart';
import '../data/two_factor_repository.dart';
import '../domain/two_factor.dart';
import 'widgets/proof_step.dart';
import 'widgets/recovery_codes_step.dart';
import 'widgets/setup_step.dart';

sealed class _Step {
  const _Step();
}

final class _ProofStep extends _Step {
  const _ProofStep();
}

final class _SetupStep extends _Step {
  const _SetupStep(this.setup, {this.loadFailed});

  /// Null while it loads.
  final TotpSetup? setup;
  final String? loadFailed;
}

final class _CodesStep extends _Step {
  const _CodesStep(this.codes);

  final List<String> codes;
}

class TwoFactorFlowScreen extends ConsumerStatefulWidget {
  const TwoFactorFlowScreen({super.key, required this.task});

  final TwoFactorTask task;

  @override
  ConsumerState<TwoFactorFlowScreen> createState() =>
      _TwoFactorFlowScreenState();
}

class _TwoFactorFlowScreenState extends ConsumerState<TwoFactorFlowScreen> {
  late _Step _step = widget.task is EnrollTwoFactor
      ? const _SetupStep(null)
      : const _ProofStep();
  Map<String, dynamic>? _session;

  TwoFactorRepository get _repository => ref.read(twoFactorRepositoryProvider);

  @override
  void initState() {
    super.initState();
    if (widget.task case EnrollTwoFactor(:final challenge)) {
      _loadEnrollment(challenge);
    }
  }

  Future<void> _loadEnrollment(String challenge) async {
    setState(() => _step = const _SetupStep(null));
    try {
      final setup = await _repository.enrollSetup(challenge);
      if (mounted) setState(() => _step = _SetupStep(setup));
    } catch (error) {
      if (!mounted || _leftSignIn(error)) return;
      final l10n = context.l10n;
      setState(
        () => _step = _SetupStep(
          null,
          loadFailed: error is UnreachableFailure
              ? l10n.authUnreachable
              : l10n.twoFactorSetupLoadFailed,
        ),
      );
    }
  }

  bool _leftSignIn(Object error) {
    if (error is! ChallengeExpiredFailure) return false;
    if (context.canPop()) context.pop<AuthFailure>(error);
    return true;
  }

  void _showCodes(List<String> codes) =>
      setState(() => _step = _CodesStep(codes));

  Future<void> _finish() async {
    final session = _session;
    if (session != null) {
      // Signed in: the router leaves the sign-in pages by itself.
      await ref.read(authControllerProvider.notifier).completeSignIn(session);
      return;
    }
    if (mounted) context.pop();
  }

  Future<void> _turnOn(String code) async {
    switch (widget.task) {
      case EnrollTwoFactor(:final challenge):
        final result = await _repository.enrollEnable(challenge, code);
        _session = result.session;
        _showCodes(result.codes);
      default:
        _showCodes(await _repository.enable(code));
    }
  }

  @override
  Widget build(BuildContext context) {
    final duration = context.motion(Spring.smooth.duration);
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Spring.smooth.curve,
      switchOutCurve: Spring.smooth.curve,
      child: KeyedSubtree(key: ValueKey(_step.runtimeType), child: _page()),
    );
  }

  Widget _page() {
    final l10n = context.l10n;
    final isEnroll = widget.task is EnrollTwoFactor;
    return switch (_step) {
      _ProofStep() => _proofPage(),
      _SetupStep(:final setup, :final loadFailed) => SetupStep(
        title: isEnroll ? l10n.twoFactorTurnOnTitle : l10n.twoFactorSetupTitle,
        text: isEnroll ? l10n.twoFactorEnrollText : l10n.twoFactorSetupText,
        setup: setup,
        loadFailed: loadFailed,
        hasSession: !isEnroll,
        onRetry: switch (widget.task) {
          EnrollTwoFactor(:final challenge) => () => _loadEnrollment(challenge),
          _ => null,
        },
        onTurnOn: _turnOn,
        onFailure: _leftSignIn,
      ),
      _CodesStep(:final codes) => RecoveryCodesStep(
        codes: codes,
        intro: switch (widget.task) {
          NewRecoveryCodes() ||
          ReplaceAuthenticator() => l10n.twoFactorCodesReplaced,
          _ => l10n.twoFactorCodesIntro,
        },
        onDone: _finish,
      ),
    };
  }

  Widget _proofPage() {
    final l10n = context.l10n;
    return switch (widget.task) {
      SetUpTwoFactor() => ProofStep(
        title: l10n.twoFactorTurnOnTitle,
        text: l10n.twoFactorPasswordHint,
        needsCode: false,
        allowsRecovery: false,
        actionLabel: l10n.twoFactorContinue,
        busyLabel: l10n.twoFactorChecking,
        onSubmit: (proof) async {
          final setup = await _repository.setup(password: proof.password);
          if (mounted) setState(() => _step = _SetupStep(setup));
        },
      ),
      ReplaceAuthenticator() => ProofStep(
        title: l10n.twoFactorReplaceTitle,
        text: l10n.twoFactorReplaceHint,
        needsCode: true,
        allowsRecovery: true,
        actionLabel: l10n.twoFactorContinue,
        busyLabel: l10n.twoFactorChecking,
        onSubmit: (proof) async {
          final setup = await _repository.setup(
            password: proof.password,
            code: proof.code,
            recoveryCode: proof.recoveryCode,
          );
          if (mounted) setState(() => _step = _SetupStep(setup));
        },
      ),
      TurnOffTwoFactor() => ProofStep(
        title: l10n.twoFactorTurnOffTitle,
        text: l10n.twoFactorTurnOffText,
        needsCode: true,
        allowsRecovery: true,
        isDanger: true,
        actionLabel: l10n.twoFactorTurnOff,
        busyLabel: l10n.twoFactorTurningOff,
        onSubmit: (proof) async {
          await _repository.disable(
            password: proof.password,
            code: proof.code,
            recoveryCode: proof.recoveryCode,
          );
          if (!mounted) return;
          context.pop();
          AppSnackbar.show(
            context,
            l10n.twoFactorTurnedOff,
            kind: SnackbarKind.success,
          );
        },
      ),
      NewRecoveryCodes() => ProofStep(
        title: l10n.twoFactorNewCodesTitle,
        text: l10n.twoFactorNewCodesText,
        needsCode: true,
        allowsRecovery: false,
        actionLabel: l10n.twoFactorNewCodes,
        busyLabel: l10n.twoFactorGettingCodes,
        onSubmit: (proof) async => _showCodes(
          await _repository.regenerateRecoveryCodes(
            password: proof.password,
            code: proof.code ?? '',
          ),
        ),
      ),
      EnrollTwoFactor() => const SizedBox.shrink(),
    };
  }
}
