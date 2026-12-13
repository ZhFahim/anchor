import 'dart:io';
import 'package:dio/dio.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../core/network/api_error.dart';
import '../../../../core/network/dio_provider.dart';
import '../../domain/auth_failure.dart';
import '../../domain/oidc_config.dart';
import '../../domain/oidc_endpoints.dart';
import '../../domain/provider_sign_out.dart';

part 'auth_service.g.dart';

@Riverpod(keepAlive: true)
AuthService authService(Ref ref) {
  final dio = ref.watch(dioProvider);
  return AuthService(dio);
}

/// A request that fails throws an [AuthFailure].
class AuthService {
  final Dio _dio;

  AuthService(this._dio);

  Future<Map<String, dynamic>> login(String email, String password) => _send(
    () => _dio.post(
      '/api/auth/login',
      data: {'email': email, 'password': password},
    ),
  );

  Future<Map<String, dynamic>> loginWithTwoFactor(
    String challenge, {
    String? code,
    String? recoveryCode,
  }) => _send(
    () => _dio.post(
      '/api/auth/login/2fa',
      data: {
        'challenge': challenge,
        'code': ?code,
        'recoveryCode': ?recoveryCode,
      },
    ),
  );

  /// The answer has tokens, or only the user while an admin still has to
  /// approve the account, or while the account has to set up two-factor.
  Future<Map<String, dynamic>> register(
    String email,
    String password,
    String name,
  ) => _send(
    () => _dio.post(
      '/api/auth/register',
      data: {'email': email, 'password': password, 'name': name},
    ),
  );

  /// The answer carries new tokens: every other session has ended.
  Future<Map<String, dynamic>> changePassword(
    String currentPassword,
    String newPassword,
  ) => _send(
    () => _dio.post(
      '/api/auth/change-password',
      data: {'currentPassword': currentPassword, 'newPassword': newPassword},
    ),
  );

  Future<void> deleteAccount(String? password) async {
    await _send<Object?>(
      () =>
          _dio.post('/api/auth/delete-account', data: {'password': ?password}),
    );
  }

  Future<Map<String, dynamic>> updateProfile({String? name}) =>
      _send(() => _dio.patch('/api/auth/profile', data: {'name': ?name}));

  Future<Map<String, dynamic>> uploadProfileImage(File imageFile) =>
      _send(() async {
        final formData = FormData.fromMap({
          'image': await MultipartFile.fromFile(
            imageFile.path,
            filename: imageFile.path.split('/').last,
          ),
        });
        return _dio.post('/api/auth/profile/image', data: formData);
      });

  Future<Map<String, dynamic>> removeProfileImage() =>
      _send(() => _dio.delete('/api/auth/profile/image'));

  Future<Map<String, dynamic>> getProfile() =>
      _send(() => _dio.get('/api/auth/me'));

  Future<OidcConfig> getOidcConfig() async {
    try {
      final response = await _dio.get('/api/auth/oidc/config');
      return OidcConfig.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (error) {
      // Older servers have no OIDC endpoint.
      if (error.response?.statusCode == 404) return const OidcConfig();
      throw authFailureOf(error);
    }
  }

  Future<String?> getRegistrationMode() async {
    try {
      final response = await _dio.get('/api/auth/registration-mode');
      final data = response.data as Map<String, dynamic>;
      return data['mode'] as String?;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      throw authFailureOf(error);
    }
  }

  /// Null unless the server asks the app to sign out of the provider too.
  Future<ProviderSignOut?> revokeRefreshToken(String? refreshToken) async {
    if (refreshToken == null || refreshToken.isEmpty) return null;
    try {
      final response = await _dio.post(
        '/api/auth/logout',
        data: {'refreshToken': refreshToken},
      );
      final data = response.data;
      final providerSignOut = data is Map ? data['providerSignOut'] : null;
      final idTokenHint = providerSignOut is Map
          ? providerSignOut['idTokenHint']
          : null;
      return idTokenHint is String && idTokenHint.isNotEmpty
          ? ProviderSignOut(idTokenHint)
          : null;
    } on Exception {
      // Local sign-out goes ahead anyway.
      return null;
    }
  }

  /// Null when the server predates the endpoint.
  Future<OidcEndpoints?> getOidcEndpoints() async {
    try {
      final response = await _dio.get('/api/auth/oidc/endpoints');
      final endpoints = OidcEndpoints.fromJson(response.data);
      if (endpoints == null) throw const ProviderSignInFailure();
      return endpoints;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      throw authFailureOf(error);
    }
  }

  Future<Map<String, dynamic>> exchangeOidcMobileToken(String accessToken) =>
      _send(
        () => _dio.post(
          '/api/auth/oidc/exchange/mobile',
          data: {'access_token': accessToken},
        ),
      );

  /// The server redeems the code with its own credentials (#118), so
  /// providers that need a client secret work too. [nonce] is the one AppAuth
  /// sent and [iss] the provider's RFC 9207 issuer, when it sends one; the
  /// server checks the ID token against both. Null when the server predates
  /// the endpoint.
  Future<Map<String, dynamic>?> exchangeOidcMobileCode(
    String code,
    String codeVerifier, {
    String? nonce,
    String? iss,
  }) async {
    final trimmedNonce = nonce?.trim();
    final trimmedIss = iss?.trim();
    try {
      final response = await _dio.post(
        '/api/auth/oidc/exchange/mobile-code',
        data: {
          'code': code,
          'code_verifier': codeVerifier,
          // Blank strings are treated like absent values, matching the
          // server's validation.
          if (trimmedNonce != null && trimmedNonce.isNotEmpty)
            'nonce': trimmedNonce,
          if (trimmedIss != null && trimmedIss.isNotEmpty) 'iss': trimmedIss,
        },
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        // Not an Anchor server answering: a proxy or a captive portal.
        throw const ProviderSignInFailure();
      }
      return data;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      throw authFailureOf(error);
    }
  }

  Future<T> _send<T>(Future<Response<dynamic>> Function() request) async {
    try {
      final response = await request();
      return response.data as T;
    } on DioException catch (error) {
      throw authFailureOf(error);
    }
  }
}

AuthFailure authFailureOf(DioException exception) {
  final apiError = exception.apiError;
  if (apiError is OfflineApiError ||
      apiError is TimeoutApiError ||
      apiError is CertificateApiError ||
      apiError is CancelledApiError) {
    return const UnreachableFailure();
  }
  final data = exception.response?.data;
  final body = data is Map ? data : const {};
  final code = body['code'];
  final params = body['params'];
  final fields = body['fields'];
  final challenge = body['challenge'];
  return AuthFailure.fromResponse(
    exception.response?.statusCode,
    body['message'],
    error: apiError,
    code: code is String ? code : null,
    params: params is Map ? params.cast<String, Object?>() : const {},
    fields: fields is List
        ? [
            for (final field in fields)
              if (field is Map && field['field'] is String)
                field['field'] as String,
          ]
        : null,
    challenge: challenge is String ? challenge : null,
  );
}
