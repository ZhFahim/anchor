import 'dart:async';

import 'package:anchor/core/storage/storage_keys.dart';
import 'package:anchor/features/auth/data/remote/auth_service.dart';
import 'package:anchor/features/auth/data/repository/auth_repository.dart';
import 'package:anchor/features/auth/domain/auth_failure.dart';
import 'package:anchor/features/auth/domain/oidc_config.dart';
import 'package:dio/dio.dart';
import 'package:flutter_appauth_platform_interface/flutter_appauth_platform_interface.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

const _session = {
  'access_token': 'anchor-access',
  'refresh_token': 'anchor-refresh',
  'user': {'id': 'u1', 'email': 'mock@example.com', 'name': 'Mock'},
};

const _enabledConfig = OidcConfig(
  enabled: true,
  providerName: 'Authentik',
  issuerUrl: 'https://auth.example.test',
  clientId: 'client-1',
);

/// A fake [AuthService] whose OIDC endpoints can be scripted per test.
class _FakeAuthService extends AuthService {
  _FakeAuthService({this.config = const OidcConfig(), this.session})
      : super(Dio());

  final OidcConfig config;
  final Map<String, dynamic>? session;
  final exchangedTokens = <String>[];
  final revokedTokens = <String?>[];

  @override
  Future<OidcConfig> getOidcConfig() async => config;

  @override
  Future<Map<String, dynamic>> exchangeOidcMobileToken(
      String accessToken) async {
    exchangedTokens.add(accessToken);
    final s = session;
    if (s == null) throw const ProviderSignInFailure('exchange failed');
    return s;
  }

  @override
  Future<void> revokeRefreshToken(String? refreshToken) async {
    revokedTokens.add(refreshToken);
  }
}

/// A fake AppAuth platform that returns whatever the test scripts.
typedef _AuthorizeHandler = FutureOr<AuthorizationTokenResponse>
    Function(AuthorizationTokenRequest);
typedef _EndSessionHandler = FutureOr<EndSessionResponse> Function(
    EndSessionRequest);

class _FakeAppAuthPlatform extends FlutterAppAuthPlatform
    with MockPlatformInterfaceMixin {
  _FakeAppAuthPlatform({_AuthorizeHandler? onAuthorize, _EndSessionHandler? onEndSession})
      : _onAuthorize = onAuthorize,
        _onEndSession = onEndSession;

  final _AuthorizeHandler? _onAuthorize;
  final _EndSessionHandler? _onEndSession;

  final authorizeRequests = <AuthorizationTokenRequest>[];
  final endSessionRequests = <EndSessionRequest>[];

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
      AuthorizationTokenRequest request) {
    authorizeRequests.add(request);
    final handler = _onAuthorize;
    if (handler == null) {
      throw FlutterAppAuthPlatformException(
        code: 'no-handler',
        platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
      );
    }
    return Future.value(handler(request));
  }

  @override
  Future<EndSessionResponse> endSession(EndSessionRequest request) {
    endSessionRequests.add(request);
    final handler = _onEndSession;
    if (handler == null) {
      throw FlutterAppAuthPlatformException(
        code: 'no-handler',
        platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
      );
    }
    return Future.value(handler(request));
  }
}

AuthorizationTokenResponse _tokenResponse(
  String accessToken, {
  String? idToken,
}) =>
    AuthorizationTokenResponse(
      accessToken,
      'refresh',
      null,
      idToken,
      'Bearer',
      ['openid', 'email', 'profile'],
      const {},
      const {},
    );

void main() {
  late _FakeAppAuthPlatform appAuth;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    appAuth = _FakeAppAuthPlatform(
      onAuthorize: (_) async => _tokenResponse('idp-token', idToken: 'id-1'),
      onEndSession: (_) async => EndSessionResponse(null),
    );
    FlutterAppAuthPlatform.instance = appAuth;
  });

  AuthRepository repo(_FakeAuthService service) =>
      AuthRepository(service, const FlutterSecureStorage());

  group('loginWithOidc', () {
    test('returns null when the user cancels', () async {
      appAuth = _FakeAppAuthPlatform(onAuthorize: (_) async {
        throw FlutterAppAuthUserCancelledException(
          code: 'cancelled',
          platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
        );
      });
      FlutterAppAuthPlatform.instance = appAuth;
      final service = _FakeAuthService(config: _enabledConfig);

      expect(await repo(service).loginWithOidc(), isNull);
    });

    test('throws ProviderSignInFailure on a platform error', () async {
      appAuth = _FakeAppAuthPlatform(onAuthorize: (_) async {
        throw FlutterAppAuthPlatformException(
          code: 'x',
          platformErrorDetails: FlutterAppAuthPlatformErrorDetails(
            errorDescription: 'something went wrong',
          ),
        );
      });
      FlutterAppAuthPlatform.instance = appAuth;
      final service = _FakeAuthService(config: _enabledConfig);

      expect(
        () => repo(service).loginWithOidc(),
        throwsA(isA<ProviderSignInFailure>()),
      );
    });

    test('throws ProviderSignInFailure on an unexpected (non-AppAuth) error',
        () async {
      appAuth = _FakeAppAuthPlatform(
          onAuthorize: (_) async => throw StateError('boom'));
      FlutterAppAuthPlatform.instance = appAuth;
      final service = _FakeAuthService(config: _enabledConfig);

      expect(
        () => repo(service).loginWithOidc(),
        throwsA(isA<ProviderSignInFailure>()),
      );
    });

    test('returns null when the IdP access token is missing', () async {
      appAuth = _FakeAppAuthPlatform(
          onAuthorize: (_) async => _tokenResponse(''));
      FlutterAppAuthPlatform.instance = appAuth;
      final service = _FakeAuthService(config: _enabledConfig);

      expect(await repo(service).loginWithOidc(), isNull);
    });

    test('throws ProviderNotSetUpFailure when OIDC is not configured',
        () async {
      final service = _FakeAuthService(); // disabled by default
      expect(
        () => repo(service).loginWithOidc(),
        throwsA(isA<ProviderNotSetUpFailure>()),
      );
    });

    test('exchanges the IdP access token and saves the session', () async {
      final service = _FakeAuthService(config: _enabledConfig, session: _session);

      final user = await repo(service).loginWithOidc();

      expect(user, isNotNull);
      expect(service.exchangedTokens, ['idp-token']);
      expect(
        await const FlutterSecureStorage()
            .read(key: StorageKeys.idpIdToken),
        'id-1',
      );
    });

    test('builds the request with the configured issuer and client id',
        () async {
      final service =
          _FakeAuthService(config: _enabledConfig, session: _session);

      await repo(service).loginWithOidc();

      expect(appAuth.authorizeRequests, hasLength(1));
      final request = appAuth.authorizeRequests.single;
      expect(request.clientId, 'client-1');
      expect(request.redirectUrl, 'anchor://oidc/callback');
      expect(request.issuer, 'https://auth.example.test');
      expect(request.scopes, ['openid', 'email', 'profile']);
    });

    test('allows insecure (http) connections for an http issuer (#250)',
        () async {
      const httpConfig = OidcConfig(
        enabled: true,
        providerName: 'Authentik',
        issuerUrl: 'http://auth.example.test',
        clientId: 'client-1',
      );
      final service = _FakeAuthService(config: httpConfig, session: _session);

      await repo(service).loginWithOidc();

      expect(
        appAuth.authorizeRequests.single.allowInsecureConnections,
        isTrue,
        reason:
            'http:// issuers need allowInsecureConnections or AppAuth crashes the process',
      );
    });

    test('keeps secure connections for an https issuer', () async {
      final service =
          _FakeAuthService(config: _enabledConfig, session: _session);

      await repo(service).loginWithOidc();

      expect(appAuth.authorizeRequests.single.allowInsecureConnections,
          isFalse);
    });
  });

  group('logout', () {
    test('ends the IdP session after an OIDC sign-in (#238)', () async {
      final service = _FakeAuthService(config: _enabledConfig, session: _session);
      final repository = repo(service);
      await repository.loginWithOidc();

      await repository.logout();

      expect(appAuth.endSessionRequests, hasLength(1));
      final request = appAuth.endSessionRequests.single;
      expect(request.idTokenHint, 'id-1');
      expect(request.issuer, 'https://auth.example.test');
    });

    test('skips the IdP end-session when signing in with a password',
        () async {
      final service = _FakeAuthService();
      final repository = repo(service);

      await repository.logout();

      expect(appAuth.endSessionRequests, isEmpty);
    });

    test('local sign-out completes even when the IdP end-session fails',
        () async {
      final service =
          _FakeAuthService(config: _enabledConfig, session: _session);
      final repository = repo(service);
      await repository.loginWithOidc();

      appAuth = _FakeAppAuthPlatform(
        onAuthorize: (_) async => _tokenResponse('idp-token', idToken: 'id-1'),
        onEndSession: (_) async {
          throw FlutterAppAuthPlatformException(
            code: 'x',
            platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
          );
        },
      );
      FlutterAppAuthPlatform.instance = appAuth;

      await repository.logout();

      expect(await const FlutterSecureStorage()
          .read(key: StorageKeys.accessToken), isNull);
    });
  });
}
