import 'dart:convert';
import 'dart:io';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/logging/log_tags.dart';
import '../../../../core/storage/secure_storage_provider.dart';
import '../../../../core/storage/storage_keys.dart';
import '../../domain/auth_failure.dart';
import '../../domain/provider_sign_out.dart';
import '../../domain/user.dart';
import '../remote/auth_service.dart';

part 'auth_repository.g.dart';

/// The scheme must match `appAuthRedirectScheme` in
/// android/app/build.gradle.kts and the URL scheme in ios/Runner/Info.plist.
const _oidcRedirectUri = 'anchor://oidc/callback';

@Riverpod(keepAlive: true)
AuthRepository authRepository(Ref ref) {
  final authService = ref.watch(authServiceProvider);
  return AuthRepository(authService, ref.watch(secureStorageProvider));
}

/// Failures are [AuthFailure]s.
class AuthRepository {
  final AuthService _authService;
  final FlutterSecureStorage _storage;

  AuthRepository(this._authService, this._storage);

  Future<void> _saveUser(User user) async {
    final userJson = user.toJson();
    await _storage.write(
      key: StorageKeys.userData,
      value: jsonEncode(userJson),
    );
  }

  Future<User?> _loadUser() async {
    final userData = await _storage.read(key: StorageKeys.userData);
    if (userData != null) {
      try {
        final userJson = jsonDecode(userData) as Map<String, dynamic>;
        return User.fromJson(userJson);
      } catch (e) {
        return null;
      }
    }
    return null;
  }

  Future<User> saveSession(Map<String, dynamic> data) async {
    final user = User.fromJson(data['user'] as Map<String, dynamic>);
    await saveTokens(data);
    await _saveUser(user);
    return user;
  }

  Future<void> saveTokens(Map<String, dynamic> data) async {
    await _storage.write(
      key: StorageKeys.accessToken,
      value: data['access_token'] as String,
    );
    await _storage.write(
      key: StorageKeys.refreshToken,
      value: data['refresh_token'] as String,
    );
  }

  Future<User> login(String email, String password) async =>
      saveSession(await _authService.login(email, password));

  Future<User> loginWithTwoFactor(
    String challenge, {
    String? code,
    String? recoveryCode,
  }) async => saveSession(
    await _authService.loginWithTwoFactor(
      challenge,
      code: code,
      recoveryCode: recoveryCode,
    ),
  );

  /// Returns null when an admin has to approve the account first. Throws
  /// [TwoFactorSetupRequiredFailure] when the account has to set up
  /// two-factor before it gets tokens.
  Future<User?> register(String email, String password, String name) async {
    final data = await _authService.register(email, password, name);
    if (data['twoFactorSetupRequired'] == true) {
      throw TwoFactorSetupRequiredFailure(data['challenge'] as String);
    }
    if (data['access_token'] == null) return null;
    return saveSession(data);
  }

  Future<ProviderSignOut?> logout() async {
    final refreshToken = await _storage.read(key: StorageKeys.refreshToken);
    final providerSignOut = await _authService.revokeRefreshToken(refreshToken);
    await _clearSession();
    return providerSignOut;
  }

  Future<void> deleteAccount(String? password) async {
    await _authService.deleteAccount(password);
    await _clearSession();
  }

  Future<void> _clearSession() async {
    await _storage.delete(key: StorageKeys.accessToken);
    await _storage.delete(key: StorageKeys.refreshToken);
    await _storage.delete(key: StorageKeys.userData);
  }

  Future<String?> getToken() {
    return _storage.read(key: StorageKeys.accessToken);
  }

  Future<User?> getCurrentUser() => _loadUser();

  Future<void> changePassword(
    String currentPassword,
    String newPassword,
  ) async {
    final data = await _authService.changePassword(
      currentPassword,
      newPassword,
    );
    if (data['access_token'] is String && data['refresh_token'] is String) {
      await saveTokens(data);
    }
  }

  /// Profile answers may leave out hasPassword; the stored value is kept then.
  Future<User> _profileFrom(Map<String, dynamic> data) async {
    final user = User.fromJson(data);
    if (data.containsKey('hasPassword')) return user;
    final stored = await _loadUser();
    return stored == null
        ? user
        : user.copyWith(hasPassword: stored.hasPassword);
  }

  Future<User> updateProfile({String? name}) async {
    final data = await _authService.updateProfile(name: name);
    final user = await _profileFrom(data);
    await _saveUser(user);
    return user;
  }

  Future<User> uploadProfileImage(File imageFile) async {
    final data = await _authService.uploadProfileImage(imageFile);
    final user = await _profileFrom(data);
    await _saveUser(user);
    return user;
  }

  Future<User> removeProfileImage() async {
    final data = await _authService.removeProfileImage();
    final user = await _profileFrom(data);
    await _saveUser(user);
    return user;
  }

  Future<User> getProfile() async {
    final data = await _authService.getProfile();
    final user = User.fromJson(data);
    await _saveUser(user);
    return user;
  }

  /// Returns null if the user cancelled.
  Future<User?> loginWithOidc() async {
    final config = await _authService.getOidcConfig();
    final issuerUrl = config.issuerUrl?.trim();
    final clientId = config.clientId;
    if (!config.enabled ||
        issuerUrl == null ||
        issuerUrl.isEmpty ||
        clientId == null ||
        clientId.isEmpty) {
      throw const ProviderNotSetUpFailure();
    }

    final provider = await _providerFor(issuerUrl);
    final AuthorizationResponse result;
    try {
      result = await FlutterAppAuth().authorize(
        AuthorizationRequest(
          clientId,
          _oidcRedirectUri,
          serviceConfiguration: provider.configuration,
          issuer: provider.issuer,
          scopes: ['openid', 'email', 'profile'],
          allowInsecureConnections: provider.isInsecure,
        ),
      );
    } on FlutterAppAuthUserCancelledException {
      return null;
    } catch (error) {
      throw _providerFailure('Provider sign-in failed', error);
    }
    final code = result.authorizationCode;
    if (code == null || code.isEmpty) return null;
    final codeVerifier = result.codeVerifier;
    final iss = result.authorizationAdditionalParameters?['iss'];

    // The server redeems the code (#118), so its client secret stays there.
    if (codeVerifier != null && codeVerifier.isNotEmpty) {
      final session = await _authService.exchangeOidcMobileCode(
        code,
        codeVerifier,
        nonce: result.nonce,
        iss: iss is String ? iss : null,
      );
      if (session != null) return saveSession(session);
    }

    // Servers from before #118 take the provider's access token instead.
    final TokenResponse token;
    try {
      token = await FlutterAppAuth().token(
        TokenRequest(
          clientId,
          _oidcRedirectUri,
          serviceConfiguration: provider.configuration,
          issuer: provider.issuer,
          authorizationCode: code,
          codeVerifier: codeVerifier,
          nonce: result.nonce,
          allowInsecureConnections: provider.isInsecure,
        ),
      );
    } catch (error) {
      throw _providerFailure('Provider token exchange failed', error);
    }
    final idpAccessToken = token.accessToken;
    if (idpAccessToken == null || idpAccessToken.isEmpty) return null;
    return saveSession(
      await _authService.exchangeOidcMobileToken(idpAccessToken),
    );
  }

  /// Signs out of the provider in its browser page. Never throws.
  Future<void> endProviderSession(ProviderSignOut signOut) async {
    try {
      final endpoints = await _authService.getOidcEndpoints();
      final endSessionEndpoint = endpoints?.endSessionEndpoint;
      if (endpoints == null || endSessionEndpoint == null) return;
      await FlutterAppAuth().endSession(
        EndSessionRequest(
          idTokenHint: signOut.idTokenHint,
          postLogoutRedirectUrl: _oidcRedirectUri,
          serviceConfiguration: AuthorizationServiceConfiguration(
            authorizationEndpoint: endpoints.authorizationEndpoint,
            tokenEndpoint: endpoints.tokenEndpoint,
            endSessionEndpoint: endSessionEndpoint,
          ),
        ),
      );
    } on FlutterAppAuthUserCancelledException {
      // Closing the provider's page early leaves only the provider signed in.
    } catch (error) {
      AppLogger.instance.warn(
        LogTags.auth,
        'Provider sign-out failed',
        error: error,
      );
    }
  }

  /// The server's endpoints when it has them; otherwise AppAuth finds them
  /// from the issuer, as servers from before #118 expect.
  Future<_Provider> _providerFor(String issuerUrl) async {
    final endpoints = await _authService.getOidcEndpoints();
    if (endpoints != null) {
      return _Provider(
        configuration: AuthorizationServiceConfiguration(
          authorizationEndpoint: endpoints.authorizationEndpoint,
          tokenEndpoint: endpoints.tokenEndpoint,
        ),
      );
    }
    // AppAuth on Android crashes the app on an issuer it can't use (#250),
    // so only a plain http(s) address reaches it, in Dart's normal form.
    final issuer = Uri.tryParse(issuerUrl);
    final scheme = issuer?.scheme;
    if (issuer == null ||
        issuer.host.isEmpty ||
        (scheme != 'http' && scheme != 'https')) {
      throw const ProviderSignInFailure();
    }
    return _Provider(issuer: issuer.toString(), isInsecure: scheme == 'http');
  }

  AuthFailure _providerFailure(String message, Object error) {
    AppLogger.instance.warn(LogTags.auth, message, error: error);
    if (error is! FlutterAppAuthPlatformException) {
      return const ProviderSignInFailure();
    }
    final detail =
        (error.platformErrorDetails.errorDescription ?? error.message)?.trim();
    return ProviderSignInFailure(
      detail == null || detail.isEmpty ? null : detail,
    );
  }
}

/// Where AppAuth finds the provider: [configuration], or discovery from
/// [issuer].
class _Provider {
  const _Provider({this.configuration, this.issuer, this.isInsecure = false});

  final AuthorizationServiceConfiguration? configuration;
  final String? issuer;

  /// AppAuth refuses plain http unless told otherwise.
  final bool isInsecure;
}
