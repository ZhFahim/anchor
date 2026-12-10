import 'dart:async';

import 'package:anchor/core/storage/storage_keys.dart';
import 'package:anchor/features/auth/data/remote/auth_service.dart';
import 'package:anchor/features/auth/data/repository/auth_repository.dart';
import 'package:anchor/features/auth/domain/auth_failure.dart';
import 'package:anchor/features/auth/domain/oidc_config.dart';
import 'package:anchor/features/auth/domain/oidc_endpoints.dart';
import 'package:anchor/features/auth/domain/provider_sign_out.dart';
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

const _endpoints = OidcEndpoints(
  authorizationEndpoint: 'https://auth.example.test/authorize',
  tokenEndpoint: 'https://auth.example.test/token',
  endSessionEndpoint: 'https://auth.example.test/logout',
);

OidcConfig _configWith(String issuerUrl) => OidcConfig(
  enabled: true,
  providerName: 'Authentik',
  issuerUrl: issuerUrl,
  clientId: 'client-1',
);

final _enabledConfig = _configWith('https://auth.example.test');

/// An [AuthService] whose OIDC answers each test scripts.
class _FakeAuthService extends AuthService {
  _FakeAuthService({
    OidcConfig? config,
    this.endpoints = _endpoints,
    this.endpointsError,
    this.mobileCodeResponse = _session,
    this.mobileCodeError,
    this.providerSignOut,
  }) : config = config ?? const OidcConfig(),
       super(Dio());

  final OidcConfig config;

  /// Null stands for a server from before the endpoint.
  final OidcEndpoints? endpoints;
  final Object? endpointsError;

  /// Null stands for a server from before the code exchange.
  final Map<String, dynamic>? mobileCodeResponse;
  final Object? mobileCodeError;
  final ProviderSignOut? providerSignOut;

  final exchangedTokens = <String>[];
  final exchangedCodes =
      <({String code, String verifier, String? nonce, String? iss})>[];
  final revokedTokens = <String?>[];

  @override
  Future<OidcConfig> getOidcConfig() async => config;

  @override
  Future<OidcEndpoints?> getOidcEndpoints() async {
    final error = endpointsError;
    if (error != null) throw error;
    return endpoints;
  }

  @override
  Future<Map<String, dynamic>?> exchangeOidcMobileCode(
    String code,
    String codeVerifier, {
    String? nonce,
    String? iss,
  }) async {
    exchangedCodes.add((
      code: code,
      verifier: codeVerifier,
      nonce: nonce,
      iss: iss,
    ));
    final error = mobileCodeError;
    if (error != null) throw error;
    return mobileCodeResponse;
  }

  @override
  Future<Map<String, dynamic>> exchangeOidcMobileToken(
    String accessToken,
  ) async {
    exchangedTokens.add(accessToken);
    return _session;
  }

  @override
  Future<ProviderSignOut?> revokeRefreshToken(String? refreshToken) async {
    revokedTokens.add(refreshToken);
    return providerSignOut;
  }
}

typedef _AuthorizeHandler =
    FutureOr<AuthorizationResponse> Function(AuthorizationRequest);
typedef _TokenHandler = FutureOr<TokenResponse> Function(TokenRequest);
typedef _EndSessionHandler =
    FutureOr<EndSessionResponse> Function(EndSessionRequest);

/// An AppAuth platform that answers as each test scripts.
class _FakeAppAuthPlatform extends FlutterAppAuthPlatform
    with MockPlatformInterfaceMixin {
  _FakeAppAuthPlatform({
    _AuthorizeHandler? onAuthorize,
    _TokenHandler? onToken,
    _EndSessionHandler? onEndSession,
  }) : _onAuthorize = onAuthorize ?? ((_) => _authResponse()),
       _onToken = onToken ?? ((_) => _tokenResponse()),
       _onEndSession = onEndSession ?? ((_) => EndSessionResponse(null));

  final _AuthorizeHandler _onAuthorize;
  final _TokenHandler _onToken;
  final _EndSessionHandler _onEndSession;

  final authorizeRequests = <AuthorizationRequest>[];
  final tokenRequests = <TokenRequest>[];
  final endSessionRequests = <EndSessionRequest>[];

  @override
  Future<AuthorizationResponse> authorize(AuthorizationRequest request) async {
    authorizeRequests.add(request);
    return _onAuthorize(request);
  }

  @override
  Future<TokenResponse> token(TokenRequest request) async {
    tokenRequests.add(request);
    return _onToken(request);
  }

  @override
  Future<EndSessionResponse> endSession(EndSessionRequest request) async {
    endSessionRequests.add(request);
    return _onEndSession(request);
  }
}

AuthorizationResponse _authResponse({
  String? code = 'app-code',
  String? codeVerifier = 'pkce-verifier',
}) => AuthorizationResponse(
  authorizationCode: code,
  codeVerifier: codeVerifier,
  nonce: 'n-1',
  authorizationAdditionalParameters: const {'iss': 'https://auth.example.test'},
);

TokenResponse _tokenResponse() => TokenResponse(
  'idp-token',
  'refresh',
  null,
  'id-1',
  'Bearer',
  const ['openid', 'email', 'profile'],
  const {},
);

FlutterAppAuthPlatformException _platformError([String? description]) =>
    FlutterAppAuthPlatformException(
      code: 'x',
      platformErrorDetails: FlutterAppAuthPlatformErrorDetails(
        errorDescription: description,
      ),
    );

FlutterAppAuthUserCancelledException _cancelled() =>
    FlutterAppAuthUserCancelledException(
      code: 'cancelled',
      platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
    );

void main() {
  late _FakeAppAuthPlatform appAuth;
  const storage = FlutterSecureStorage();

  void useAppAuth(_FakeAppAuthPlatform platform) {
    appAuth = platform;
    FlutterAppAuthPlatform.instance = platform;
  }

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    useAppAuth(_FakeAppAuthPlatform());
  });

  AuthRepository repo(_FakeAuthService service) =>
      AuthRepository(service, storage);

  group('signing in with the provider', () {
    test('uses the server’s endpoints instead of discovery (#250)', () async {
      await repo(_FakeAuthService(config: _enabledConfig)).loginWithOidc();

      final request = appAuth.authorizeRequests.single;
      expect(request.clientId, 'client-1');
      expect(request.redirectUrl, 'anchor://oidc/callback');
      expect(request.scopes, ['openid', 'email', 'profile']);
      expect(request.issuer, isNull);
      expect(request.allowInsecureConnections, isFalse);
      final configuration = request.serviceConfiguration!;
      expect(
        configuration.authorizationEndpoint,
        'https://auth.example.test/authorize',
      );
      expect(configuration.tokenEndpoint, 'https://auth.example.test/token');
    });

    test('has the server redeem the code (#118)', () async {
      final service = _FakeAuthService(config: _enabledConfig);

      final user = await repo(service).loginWithOidc();

      expect(user?.id, 'u1');
      expect(service.exchangedCodes.single, (
        code: 'app-code',
        verifier: 'pkce-verifier',
        nonce: 'n-1',
        iss: 'https://auth.example.test',
      ));
      expect(appAuth.tokenRequests, isEmpty);
      expect(service.exchangedTokens, isEmpty);
      expect(await storage.read(key: StorageKeys.accessToken), 'anchor-access');
    });

    test('keeps the server’s refusal instead of trying another way', () async {
      final service = _FakeAuthService(
        config: _enabledConfig,
        mobileCodeError: const TwoFactorRequiredFailure('challenge-1'),
      );

      await expectLater(
        repo(service).loginWithOidc(),
        throwsA(isA<TwoFactorRequiredFailure>()),
      );
      expect(appAuth.tokenRequests, isEmpty);
    });

    test('returns null when the person cancels', () async {
      useAppAuth(_FakeAppAuthPlatform(onAuthorize: (_) => throw _cancelled()));

      expect(
        await repo(_FakeAuthService(config: _enabledConfig)).loginWithOidc(),
        isNull,
      );
    });

    test('returns null when the provider sends no code', () async {
      useAppAuth(
        _FakeAppAuthPlatform(onAuthorize: (_) => _authResponse(code: '')),
      );

      expect(
        await repo(_FakeAuthService(config: _enabledConfig)).loginWithOidc(),
        isNull,
      );
    });

    test('passes on the provider’s error text', () async {
      useAppAuth(
        _FakeAppAuthPlatform(
          onAuthorize: (_) => throw _platformError('access_denied'),
        ),
      );

      await expectLater(
        repo(_FakeAuthService(config: _enabledConfig)).loginWithOidc(),
        throwsA(
          isA<ProviderSignInFailure>().having(
            (failure) => failure.detail,
            'detail',
            'access_denied',
          ),
        ),
      );
    });

    test('turns any other error into a provider failure', () async {
      useAppAuth(
        _FakeAppAuthPlatform(onAuthorize: (_) => throw StateError('boom')),
      );

      await expectLater(
        repo(_FakeAuthService(config: _enabledConfig)).loginWithOidc(),
        throwsA(isA<ProviderSignInFailure>()),
      );
    });

    test('says so when the server has no provider', () async {
      await expectLater(
        repo(_FakeAuthService()).loginWithOidc(),
        throwsA(isA<ProviderNotSetUpFailure>()),
      );
    });

    test('fails when the server can’t reach the provider', () async {
      final service = _FakeAuthService(
        config: _enabledConfig,
        endpointsError: const ProviderSignInFailure(),
      );

      await expectLater(
        repo(service).loginWithOidc(),
        throwsA(isA<ProviderSignInFailure>()),
      );
      expect(appAuth.authorizeRequests, isEmpty);
    });
  });

  group('signing in on a server from before #118', () {
    _FakeAuthService olderServer(String issuerUrl) => _FakeAuthService(
      config: _configWith(issuerUrl),
      endpoints: null,
      mobileCodeResponse: null,
    );

    test(
      'finds the provider from the issuer and redeems the code itself',
      () async {
        final service = olderServer('https://auth.example.test');

        final user = await repo(service).loginWithOidc();

        expect(user?.id, 'u1');
        expect(
          appAuth.authorizeRequests.single.issuer,
          'https://auth.example.test',
        );
        final token = appAuth.tokenRequests.single;
        expect(token.authorizationCode, 'app-code');
        expect(token.codeVerifier, 'pkce-verifier');
        expect(token.nonce, 'n-1');
        expect(service.exchangedTokens, ['idp-token']);
      },
    );

    test('hands AppAuth the issuer in its normal form (#250)', () async {
      await repo(olderServer('  HTTPS://Auth.Example.test  ')).loginWithOidc();

      expect(
        appAuth.authorizeRequests.single.issuer,
        'https://auth.example.test',
      );
    });

    test('lets AppAuth use a plain http issuer', () async {
      await repo(olderServer('http://auth.example.test')).loginWithOidc();

      expect(appAuth.authorizeRequests.single.allowInsecureConnections, isTrue);
      expect(appAuth.tokenRequests.single.allowInsecureConnections, isTrue);
    });

    for (final issuerUrl in ['auth.example.test', 'https://', 'ftp://host']) {
      test('never hands AppAuth the issuer "$issuerUrl" (#250)', () async {
        await expectLater(
          repo(olderServer(issuerUrl)).loginWithOidc(),
          throwsA(isA<ProviderSignInFailure>()),
        );
        expect(appAuth.authorizeRequests, isEmpty);
      });
    }

    test('passes on the provider’s error from the token exchange', () async {
      useAppAuth(
        _FakeAppAuthPlatform(
          onToken: (_) => throw _platformError('invalid_client'),
        ),
      );

      await expectLater(
        repo(olderServer('https://auth.example.test')).loginWithOidc(),
        throwsA(
          isA<ProviderSignInFailure>().having(
            (failure) => failure.detail,
            'detail',
            'invalid_client',
          ),
        ),
      );
    });
  });

  group('signing out', () {
    Future<void> signedIn() async {
      await storage.write(key: StorageKeys.accessToken, value: 'anchor-access');
      await storage.write(
        key: StorageKeys.refreshToken,
        value: 'anchor-refresh',
      );
    }

    test('returns the provider sign-out the server asks for', () async {
      await signedIn();
      final service = _FakeAuthService(
        providerSignOut: const ProviderSignOut('id-1'),
      );

      final providerSignOut = await repo(service).logout();

      expect(service.revokedTokens, ['anchor-refresh']);
      expect(providerSignOut?.idTokenHint, 'id-1');
      expect(await storage.read(key: StorageKeys.accessToken), isNull);
      expect(await storage.read(key: StorageKeys.refreshToken), isNull);
    });

    test('returns nothing when sign-out sync is off', () async {
      await signedIn();

      expect(await repo(_FakeAuthService()).logout(), isNull);
      expect(await storage.read(key: StorageKeys.accessToken), isNull);
    });

    test('opens the provider’s sign-out page', () async {
      await repo(
        _FakeAuthService(),
      ).endProviderSession(const ProviderSignOut('id-1'));

      final request = appAuth.endSessionRequests.single;
      expect(request.idTokenHint, 'id-1');
      expect(request.postLogoutRedirectUrl, 'anchor://oidc/callback');
      expect(
        request.serviceConfiguration?.endSessionEndpoint,
        'https://auth.example.test/logout',
      );
    });

    test('skips a provider without a sign-out page', () async {
      final service = _FakeAuthService(
        endpoints: const OidcEndpoints(
          authorizationEndpoint: 'https://auth.example.test/authorize',
          tokenEndpoint: 'https://auth.example.test/token',
        ),
      );

      await repo(service).endProviderSession(const ProviderSignOut('id-1'));

      expect(appAuth.endSessionRequests, isEmpty);
    });

    test('never fails: closing the page early is fine', () async {
      useAppAuth(_FakeAppAuthPlatform(onEndSession: (_) => throw _cancelled()));

      await repo(
        _FakeAuthService(),
      ).endProviderSession(const ProviderSignOut('id-1'));
    });

    test('never fails: a provider error is fine', () async {
      useAppAuth(
        _FakeAppAuthPlatform(onEndSession: (_) => throw _platformError()),
      );

      await repo(
        _FakeAuthService(),
      ).endProviderSession(const ProviderSignOut('id-1'));
    });

    test('never fails: a server that can’t be reached is fine', () async {
      final service = _FakeAuthService(
        endpointsError: const UnreachableFailure(),
      );

      await repo(service).endProviderSession(const ProviderSignOut('id-1'));

      expect(appAuth.endSessionRequests, isEmpty);
    });
  });
}
