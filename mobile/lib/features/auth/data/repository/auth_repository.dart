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

  Future<void> logout() async {
    final refreshToken = await _storage.read(key: StorageKeys.refreshToken);
    if (refreshToken != null) {
      await _authService.revokeRefreshToken(refreshToken);
    }
    final idToken = await _storage.read(key: StorageKeys.idpIdToken);
    final issuerUrl = await _storage.read(key: StorageKeys.idpIssuerUrl);
    // Local sign-out first: the browser round-trip to the provider must
    // never leave the app half-signed-out if the user never returns from
    // the logout tab.
    await _clearSession();
    await _endProviderSession(idToken: idToken, issuerUrl: issuerUrl);
  }

  Future<void> deleteAccount(String? password) async {
    await _authService.deleteAccount(password);
    await _clearSession();
  }

  Future<void> _clearSession() async {
    await _storage.delete(key: StorageKeys.accessToken);
    await _storage.delete(key: StorageKeys.refreshToken);
    await _storage.delete(key: StorageKeys.userData);
    await _storage.delete(key: StorageKeys.idpIdToken);
    await _storage.delete(key: StorageKeys.idpIssuerUrl);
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

    // Hints from a previous sign-in must not survive into this one: if this
    // login yields no id token, logout must not end the previous provider's
    // session.
    await _storage.delete(key: StorageKeys.idpIdToken);
    await _storage.delete(key: StorageKeys.idpIssuerUrl);

    // AppAuth's Android connection builder rejects anything that does not
    // parse as a strict https URL with a fatal native crash inside its
    // discovery AsyncTask (#250) — a pasted issuer with surrounding
    // whitespace passes the server's own checks but kills the app, because
    // Node strips the space while Android's Uri yields no scheme. Normalize
    // here, and fail as a user-facing error when it still has no http(s)
    // scheme, so bad configuration can never crash the process.
    final issuer = Uri.tryParse(issuerUrl);
    final scheme = issuer?.scheme;
    if (issuer == null ||
        issuer.host.isEmpty ||
        (scheme != 'http' && scheme != 'https')) {
      throw const ProviderSignInFailure(
        'The provider URL is not a valid http:// or https:// address.',
      );
    }

    // http:// issuers (self-hosted setups on a LAN without TLS) need the
    // insecure connection builder for the same reason.
    final insecure = scheme == 'http';
    final request = AuthorizationRequest(
      clientId,
      _oidcRedirectUri,
      issuer: issuerUrl,
      scopes: ['openid', 'email', 'profile'],
      allowInsecureConnections: insecure,
    );

    final AuthorizationResponse result;
    try {
      result = await FlutterAppAuth().authorize(request);
    } on FlutterAppAuthUserCancelledException {
      return null;
    } on FlutterAppAuthPlatformException catch (error) {
      AppLogger.instance.warn(
        LogTags.auth,
        'Provider sign-in failed',
        error: error,
      );
      final details = error.platformErrorDetails;
      final detail = details.errorDescription ?? error.message;
      throw ProviderSignInFailure(
        detail == null || detail.trim().isEmpty ? null : detail.trim(),
      );
    } catch (error) {
      AppLogger.instance.warn(
        LogTags.auth,
        'Provider sign-in failed',
        error: error,
      );
      throw const ProviderSignInFailure();
    }
    final code = result.authorizationCode;
    final codeVerifier = result.codeVerifier;
    // AppAuth generates a nonce automatically and real providers echo it
    // into the id token; providers that support RFC 9207 also return `iss`.
    // Both must ride along or the server-side validation rejects the id
    // token.
    final nonce = result.nonce;
    final iss = result.authorizationAdditionalParameters?['iss'];
    if (code == null || code.isEmpty) {
      return null;
    }

    // The server performs the token exchange with its configured credentials,
    // so providers that require a client secret work too (#118). Older
    // servers without the endpoint fall back to the direct exchange.
    Map<String, dynamic>? session;
    String? idToken;
    if (codeVerifier != null && codeVerifier.isNotEmpty) {
      final response = await _authService.exchangeOidcMobileCode(
        code,
        codeVerifier,
        nonce: nonce,
        iss: iss is String ? iss : null,
      );
      if (response != null) {
        session = response;
        idToken =
            response['id_token'] is String ? response['id_token'] as String : null;
      }
    }
    if (session == null) {
      final TokenResponse token;
      try {
        token = await _exchangeCodeLocally(
          clientId,
          issuerUrl,
          insecure,
          code,
          codeVerifier,
          nonce,
        );
      } on FlutterAppAuthPlatformException catch (error) {
        AppLogger.instance.warn(
          LogTags.auth,
          'Provider token exchange failed',
          error: error,
        );
        final details = error.platformErrorDetails;
        final detail = details.errorDescription ?? error.message;
        throw ProviderSignInFailure(
          detail == null || detail.trim().isEmpty ? null : detail.trim(),
        );
      } catch (error) {
        AppLogger.instance.warn(
          LogTags.auth,
          'Provider token exchange failed',
          error: error,
        );
        throw const ProviderSignInFailure();
      }
      final idpAccessToken = token.accessToken;
      if (idpAccessToken == null || idpAccessToken.isEmpty) {
        return null;
      }
      session = await _authService.exchangeOidcMobileToken(idpAccessToken);
      idToken = token.idToken;
    }

    // Keep the IdP id token + issuer so logout can end the provider session
    // too (RP-initiated logout, #238).
    if (idToken != null && idToken.isNotEmpty) {
      await _storage.write(key: StorageKeys.idpIdToken, value: idToken);
      await _storage.write(key: StorageKeys.idpIssuerUrl, value: issuerUrl);
    }

    return saveSession(session);
  }

  /// Fallback for older servers: exchange the code on the device (#118 note —
  /// this is the pre-existing public-client path).
  Future<TokenResponse> _exchangeCodeLocally(
    String clientId,
    String issuerUrl,
    bool insecure,
    String code,
    String? codeVerifier,
    String? nonce,
  ) async {
    return FlutterAppAuth().token(
      TokenRequest(
        clientId,
        _oidcRedirectUri,
        issuer: issuerUrl,
        authorizationCode: code,
        codeVerifier: codeVerifier,
        nonce: nonce,
        allowInsecureConnections: insecure,
      ),
    );
  }

  /// Ends the IdP session when the sign-in came from OIDC (#238), so signing
  /// out of Anchor signs out of the provider as well. A provider failure must
  /// never block the local sign-out — the caller clears the local session
  /// first.
  Future<void> _endProviderSession({
    required String? idToken,
    required String? issuerUrl,
  }) async {
    if (idToken == null || issuerUrl == null || issuerUrl.isEmpty) return;

    final issuer = Uri.tryParse(issuerUrl);
    try {
      await FlutterAppAuth().endSession(
        EndSessionRequest(
          idTokenHint: idToken,
          // Sends the browser back to the app when the provider finishes,
          // instead of stranding the user on the provider's page.
          postLogoutRedirectUrl: _oidcRedirectUri,
          issuer: issuerUrl,
          allowInsecureConnections: issuer?.scheme == 'http',
        ),
      );
    } catch (error) {
      AppLogger.instance.warn(
        LogTags.auth,
        'Ending the provider session failed',
        error: error,
      );
    }
  }
}
