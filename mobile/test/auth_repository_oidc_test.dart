import 'package:anchor/features/auth/data/remote/auth_service.dart';
import 'package:anchor/features/auth/data/repository/auth_repository.dart';
import 'package:anchor/features/auth/domain/auth_failure.dart';
import 'package:anchor/features/auth/domain/oidc_config.dart';
import 'package:dio/dio.dart';
import 'package:flutter_appauth_platform_interface/flutter_appauth_platform_interface.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

const _enabledConfig = OidcConfig(
  enabled: true,
  providerName: 'Authentik',
  issuerUrl: 'https://auth.example.test',
  clientId: 'client-1',
);

const _session = {
  'access_token': 'anchor-access',
  'refresh_token': 'anchor-refresh',
  'user': {'id': 'u1', 'email': 'mock@example.com', 'name': 'Mock'},
};

/// A fake [AuthService] whose OIDC endpoints can be scripted per test.
class _FakeAuthService extends AuthService {
  _FakeAuthService({this.config = const OidcConfig(), this.session})
      : super(Dio());

  final OidcConfig config;
  final Map<String, dynamic>? session;
  final exchangedTokens = <String>[];

  @override
  Future<OidcConfig> getOidcConfig() async => config;

  @override
  Future<Map<String, dynamic>> exchangeOidcMobileToken(String accessToken) async {
    exchangedTokens.add(accessToken);
    final s = session;
    if (s == null) throw const ProviderSignInFailure('exchange failed');
    return s;
  }
}

/// A fake AppAuth platform that returns whatever the test scripts.
class _FakeAppAuthPlatform extends FlutterAppAuthPlatform
    with MockPlatformInterfaceMixin {
  _FakeAppAuthPlatform(this._onAuthorize);

  final Future<AuthorizationTokenResponse> Function(
    AuthorizationTokenRequest,
  ) _onAuthorize;

  final requests = <AuthorizationTokenRequest>[];

  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(
    AuthorizationTokenRequest request,
  ) {
    requests.add(request);
    return _onAuthorize(request);
  }
}

AuthorizationTokenResponse _tokenResponse(String accessToken) =>
    AuthorizationTokenResponse(accessToken, 'refresh', null, 'id', 'Bearer', [
      'openid',
      'email',
      'profile',
    ], const {}, {});

void main() {
  late _FakeAppAuthPlatform appAuth;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    appAuth = _FakeAppAuthPlatform((_) async => _tokenResponse('idp-token'));
    FlutterAppAuthPlatform.instance = appAuth;
  });

  AuthRepository repo(_FakeAuthService service) =>
      AuthRepository(service, const FlutterSecureStorage());

  group('loginWithOidc', () {
    test('returns null when the user cancels', () async {
      appAuth = _FakeAppAuthPlatform((_) =>
          throw FlutterAppAuthUserCancelledException(
            code: 'cancelled',
            platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
          ));
      FlutterAppAuthPlatform.instance = appAuth;
      final service = _FakeAuthService(config: _enabledConfig);

      expect(await repo(service).loginWithOidc(), isNull);
    });

    test('throws ProviderSignInFailure on a platform error', () async {
      appAuth = _FakeAppAuthPlatform((_) =>
          throw FlutterAppAuthPlatformException(
            code: 'x',
            platformErrorDetails: FlutterAppAuthPlatformErrorDetails(
              errorDescription: 'something went wrong',
            ),
          ));
      FlutterAppAuthPlatform.instance = appAuth;
      final service = _FakeAuthService(config: _enabledConfig);

      expect(
        () => repo(service).loginWithOidc(),
        throwsA(isA<ProviderSignInFailure>()),
      );
    });

    test('throws ProviderSignInFailure on an unexpected (non-AppAuth) error',
        () async {
      appAuth = _FakeAppAuthPlatform((_) async => throw StateError('boom'));
      FlutterAppAuthPlatform.instance = appAuth;
      final service = _FakeAuthService(config: _enabledConfig);

      expect(
        () => repo(service).loginWithOidc(),
        throwsA(isA<ProviderSignInFailure>()),
      );
    });

    test('returns null when the IdP access token is missing', () async {
      appAuth = _FakeAppAuthPlatform((_) async => _tokenResponse(''));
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
      final service = _FakeAuthService(
        config: _enabledConfig,
        session: {
          'access_token': 'anchor-access',
          'refresh_token': 'anchor-refresh',
          'user': {
            'id': 'u1',
            'email': 'mock@example.com',
            'name': 'Mock',
          },
        },
      );

      final user = await repo(service).loginWithOidc();

      expect(user, isNotNull);
      expect(service.exchangedTokens, ['idp-token']);
      expect(await const FlutterSecureStorage().read(key: 'access_token'),
          'anchor-access');
    });

    test('builds the request with the configured issuer and client id', () async {
      final service = _FakeAuthService(
        config: _enabledConfig,
        session: {
          'access_token': 'anchor-access',
          'refresh_token': 'anchor-refresh',
          'user': {
            'id': 'u1',
            'email': 'mock@example.com',
            'name': 'Mock',
          },
        },
      );

      await repo(service).loginWithOidc();

      expect(appAuth.requests, hasLength(1));
      final request = appAuth.requests.single;
      expect(request.clientId, 'client-1');
      expect(request.redirectUrl, 'anchor://oidc/callback');
      expect(request.issuer, 'https://auth.example.test');
      expect(request.scopes, ['openid', 'email', 'profile']);
    });

    test('allows insecure (http) connections for an http issuer (#250)', () async {
      // Reproduces the native crash: with an http:// issuer URL, AppAuth's
      // DefaultConnectionBuilder throws "only https connections are
      // permitted" inside an AsyncTask, which kills the process (#250).
      // The app must opt into insecure connections for such issuers.
      const httpConfig = OidcConfig(
        enabled: true,
        providerName: 'Authentik',
        issuerUrl: 'http://auth.example.test',
        clientId: 'client-1',
      );
      final service = _FakeAuthService(config: httpConfig, session: _session);

      await repo(service).loginWithOidc();

      expect(
        appAuth.requests.single.allowInsecureConnections,
        isTrue,
        reason:
            'http:// issuers need allowInsecureConnections or AppAuth crashes the process',
      );
    });

    test('keeps secure connections for an https issuer', () async {
      final service = _FakeAuthService(config: _enabledConfig, session: _session);

      await repo(service).loginWithOidc();

      expect(appAuth.requests.single.allowInsecureConnections, isFalse);
    });
  });
}
