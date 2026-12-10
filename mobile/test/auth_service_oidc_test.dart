import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:anchor/features/auth/data/remote/auth_service.dart';
import 'package:anchor/features/auth/domain/auth_failure.dart';
import 'package:anchor/features/auth/presentation/auth_error_message.dart';
import 'package:anchor/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Serves one canned HTTP answer per test, straight from the adapter.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.answer);

  final (int, Object?) answer;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future? cancelFuture,
  ) async {
    lastOptions = options;
    final (status, data) = answer;
    final bytes = utf8.encode(jsonEncode(data ?? ''));
    return ResponseBody(
      Stream.value(bytes),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  RequestOptions? lastOptions;

  @override
  void close({bool force = false}) {}
}

AuthService _service((int, Object?) answer) {
  final adapter = _FakeAdapter(answer);
  return AuthService(Dio()..httpClientAdapter = adapter);
}

void main() {
  group('exchangeOidcMobileCode', () {
    test(
      'returns null on 404 (older server) so the caller can fall back',
      () async {
        final service = _service((404, {'message': 'not found'}));

        expect(await service.exchangeOidcMobileCode('c', 'v'), isNull);
      },
    );

    test('returns the session map on success', () async {
      final service = _service((201, {'access_token': 't'}));

      expect(
        await service.exchangeOidcMobileCode('c', 'v', nonce: 'n', iss: 'iss'),
        {'access_token': 't'},
      );
    });

    test('sends the code, verifier, nonce, and iss in the body', () async {
      final adapter = _FakeAdapter((201, {}));
      final service = AuthService(Dio()..httpClientAdapter = adapter);

      await service.exchangeOidcMobileCode(
        'c',
        'v',
        nonce: 'n-1',
        iss: 'https://idp.example.com',
      );

      expect(adapter.lastOptions?.data, {
        'code': 'c',
        'code_verifier': 'v',
        'nonce': 'n-1',
        'iss': 'https://idp.example.com',
      });
    });

    test('omits nonce and iss when it has none', () async {
      final adapter = _FakeAdapter((201, {}));
      final service = AuthService(Dio()..httpClientAdapter = adapter);

      await service.exchangeOidcMobileCode('c', 'v');

      expect(adapter.lastOptions?.data, {'code': 'c', 'code_verifier': 'v'});
    });

    test('treats whitespace-only nonce and iss as absent', () async {
      final adapter = _FakeAdapter((201, {}));
      final service = AuthService(Dio()..httpClientAdapter = adapter);

      await service.exchangeOidcMobileCode('c', 'v', nonce: '   ', iss: ' ');

      expect(adapter.lastOptions?.data, {'code': 'c', 'code_verifier': 'v'});
    });

    test('throws an AuthFailure on a server error', () async {
      final service = _service((
        400,
        {'message': 'invalid_grant', 'code': 'OIDC_SIGN_IN_FAILED'},
      ));

      expect(
        () => service.exchangeOidcMobileCode('c', 'v'),
        throwsA(isA<AuthFailure>()),
      );
    });

    test(
      'treats a 200 that is not the expected JSON as a provider failure',
      () async {
        final service = _service((200, 'not the endpoint you think'));

        expect(
          () => service.exchangeOidcMobileCode('c', 'v'),
          throwsA(isA<ProviderSignInFailure>()),
        );
      },
    );
  });

  group('getOidcEndpoints', () {
    test('reads the provider’s endpoints', () async {
      final endpoints = await _service((
        200,
        {
          'authorizationEndpoint': 'https://idp.example.com/authorize',
          'tokenEndpoint': 'https://idp.example.com/token',
          'endSessionEndpoint': 'https://idp.example.com/logout',
        },
      )).getOidcEndpoints();

      expect(
        endpoints?.authorizationEndpoint,
        'https://idp.example.com/authorize',
      );
      expect(endpoints?.tokenEndpoint, 'https://idp.example.com/token');
      expect(endpoints?.endSessionEndpoint, 'https://idp.example.com/logout');
    });

    test('returns null on a server from before the endpoint', () async {
      expect(
        await _service((404, {'message': 'Not Found'})).getOidcEndpoints(),
        isNull,
      );
    });

    test('fails when an endpoint is missing', () async {
      await expectLater(
        _service((
          200,
          {'authorizationEndpoint': 'https://idp.example.com/a'},
        )).getOidcEndpoints(),
        throwsA(isA<ProviderSignInFailure>()),
      );
    });

    test('fails when the server can’t reach the provider', () async {
      await expectLater(
        _service((
          500,
          {'message': 'x', 'code': 'OIDC_MISCONFIGURED'},
        )).getOidcEndpoints(),
        throwsA(isA<ProviderSignInFailure>()),
      );
    });
  });

  group('revokeRefreshToken', () {
    test(
      'returns the ID token when the server asks for a provider sign-out',
      () async {
        final signOut = await _service((
          201,
          {
            'providerSignOut': {
              'url': 'https://idp.example.com/logout?x',
              'idTokenHint': 'id-1',
            },
          },
        )).revokeRefreshToken('refresh');

        expect(signOut?.idTokenHint, 'id-1');
      },
    );

    test('returns nothing when the server does not', () async {
      expect(await _service((201, {})).revokeRefreshToken('refresh'), isNull);
    });

    test('returns nothing when the request fails', () async {
      expect(
        await _service((500, {'message': 'x'})).revokeRefreshToken('refresh'),
        isNull,
      );
    });
  });

  group('the server’s provider errors', () {
    final english = lookupAppLocalizations(const Locale('en'));

    test('show the provider’s own text', () async {
      final failure =
          await _service((
                500,
                {
                  'message':
                      'OIDC provider error: Client authentication failed',
                  'code': 'OIDC_PROVIDER_ERROR',
                  'params': {'detail': 'Client authentication failed'},
                },
              ))
              .exchangeOidcMobileCode('c', 'v')
              .then<Object>((_) => 'worked', onError: (Object error) => error);

      expect(
        authErrorMessageOf(failure, english).text,
        'Couldn’t sign in with your provider: Client authentication failed',
      );
    });

    test('read as a provider failure without text of their own', () async {
      final failure =
          await _service((
                500,
                {
                  'message': 'Failed to complete the provider sign-in.',
                  'code': 'OIDC_SIGN_IN_FAILED',
                },
              ))
              .exchangeOidcMobileCode('c', 'v')
              .then<Object>((_) => 'worked', onError: (Object error) => error);

      expect(
        authErrorMessageOf(failure, english).text,
        english.authProviderFailed,
      );
    });
  });
}
