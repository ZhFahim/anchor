import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/data/repository/auth_repository.dart';
import '../domain/two_factor.dart';
import 'two_factor_service.dart';

part 'two_factor_repository.g.dart';

@Riverpod(keepAlive: true)
TwoFactorRepository twoFactorRepository(Ref ref) => TwoFactorRepository(
  ref.watch(twoFactorServiceProvider),
  ref.watch(authRepositoryProvider),
);

/// Failures are AuthFailures.
class TwoFactorRepository {
  TwoFactorRepository(this._service, this._auth);

  final TwoFactorService _service;
  final AuthRepository _auth;

  Future<TwoFactorStatus> status() => _service.status();

  Future<TotpSetup> setup({
    required String password,
    String? code,
    String? recoveryCode,
  }) => _service.setup(
    password: password,
    code: code,
    recoveryCode: recoveryCode,
  );

  Future<List<String>> enable(String code) async {
    final data = await _service.enable(code);
    await _auth.saveTokens(data);
    return recoveryCodesOf(data);
  }

  Future<void> disable({
    required String password,
    String? code,
    String? recoveryCode,
  }) => _service.disable(
    password: password,
    code: code,
    recoveryCode: recoveryCode,
  );

  Future<List<String>> regenerateRecoveryCodes({
    required String password,
    required String code,
  }) => _service.regenerateRecoveryCodes(password: password, code: code);

  Future<TotpSetup> enrollSetup(String challenge) =>
      _service.enrollSetup(challenge);

  Future<({List<String> codes, Map<String, dynamic> session})> enrollEnable(
    String challenge,
    String code,
  ) async {
    final data = await _service.enrollEnable(challenge, code);
    return (codes: recoveryCodesOf(data), session: data);
  }
}
