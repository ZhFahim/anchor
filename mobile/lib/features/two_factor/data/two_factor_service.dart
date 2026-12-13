import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/network/dio_provider.dart';
import '../../auth/data/remote/auth_service.dart';
import '../domain/two_factor.dart';

part 'two_factor_service.g.dart';

@Riverpod(keepAlive: true)
TwoFactorService twoFactorService(Ref ref) =>
    TwoFactorService(ref.watch(dioProvider));

/// A request that fails throws an AuthFailure.
class TwoFactorService {
  TwoFactorService(this._dio);

  final Dio _dio;

  /// A server from before two-factor answers 404: it offers none.
  Future<TwoFactorStatus> status() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/auth/2fa');
      return TwoFactorStatus.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        return TwoFactorStatus.fromJson(const {});
      }
      throw authFailureOf(error);
    }
  }

  Future<TotpSetup> setup({
    required String password,
    String? code,
    String? recoveryCode,
  }) async => TotpSetup.fromJson(
    await _send(
      () => _dio.post(
        '/api/auth/2fa/setup',
        data: {
          'password': password,
          'code': ?code,
          'recoveryCode': ?recoveryCode,
        },
      ),
    ),
  );

  Future<Map<String, dynamic>> enable(String code) =>
      _send(() => _dio.post('/api/auth/2fa/enable', data: {'code': code}));

  Future<void> disable({
    required String password,
    String? code,
    String? recoveryCode,
  }) async {
    await _send<Object?>(
      () => _dio.post(
        '/api/auth/2fa/disable',
        data: {
          'password': password,
          'code': ?code,
          'recoveryCode': ?recoveryCode,
        },
      ),
    );
  }

  Future<List<String>> regenerateRecoveryCodes({
    required String password,
    required String code,
  }) async => recoveryCodesOf(
    await _send(
      () => _dio.post(
        '/api/auth/2fa/recovery-codes',
        data: {'password': password, 'code': code},
      ),
    ),
  );

  Future<TotpSetup> enrollSetup(String challenge) async => TotpSetup.fromJson(
    await _send(
      () => _dio.post(
        '/api/auth/enroll/totp/setup',
        data: {'challenge': challenge},
      ),
    ),
  );

  Future<Map<String, dynamic>> enrollEnable(String challenge, String code) =>
      _send(
        () => _dio.post(
          '/api/auth/enroll/totp/enable',
          data: {'challenge': challenge, 'code': code},
        ),
      );

  Future<T> _send<T>(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data as T;
    } on DioException catch (error) {
      throw authFailureOf(error);
    }
  }
}

List<String> recoveryCodesOf(Map<String, dynamic> data) => [
  for (final code in data['recoveryCodes'] as List<dynamic>) code as String,
];
