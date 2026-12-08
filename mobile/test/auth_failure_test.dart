import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anchor/core/network/api_error.dart';
import 'package:anchor/features/auth/data/remote/auth_service.dart';
import 'package:anchor/features/auth/domain/auth_failure.dart';
import 'package:anchor/features/auth/domain/oidc_config.dart';
import 'package:anchor/features/auth/presentation/auth_error_message.dart';
import 'package:anchor/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.respond, {this.onRequest});

  final Future<ResponseBody> Function() respond;
  final void Function(RequestOptions options)? onRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    await requestStream?.drain<void>();
    onRequest?.call(options);
    return respond();
  }

  @override
  void close({bool force = false}) {}
}

AuthService _answering(
  int status,
  Object message, [
  Map<String, Object> extra = const {},
]) {
  final dio = Dio(BaseOptions(baseUrl: 'https://anchor.test'))
    ..httpClientAdapter = _FakeServer(
      () async => ResponseBody.fromString(
        jsonEncode({'statusCode': status, 'message': message, ...extra}),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  return AuthService(dio);
}

AuthService _answeringBody(int status, Map<String, Object?> body) {
  final dio = Dio(BaseOptions(baseUrl: 'https://anchor.test'))
    ..httpClientAdapter = _FakeServer(
      () async => ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      ),
    );
  return AuthService(dio);
}

Future<AuthFailure> _failureOf(Future<Object?> request) async {
  try {
    await request;
  } on AuthFailure catch (failure) {
    return failure;
  }
  throw StateError('The request worked');
}

Future<AuthFailure> _loginFailure(
  int status,
  Object message, [
  Map<String, Object> extra = const {},
]) async {
  try {
    await _answering(status, message, extra).login('ada@example.com', 'secret');
  } on AuthFailure catch (failure) {
    return failure;
  }
  throw StateError('Signing in worked');
}

final _english = lookupAppLocalizations(const Locale('en'));

void main() {
  group('the server’s sign-in options', () {
    test('a server too old to have them offers passwords only', () async {
      expect(
        await _answering(404, 'Not Found').getOidcConfig(),
        const OidcConfig(),
      );
      expect(await _answering(404, 'Not Found').getRegistrationMode(), isNull);
    });

    test('a server that can’t be reached is not taken for one without '
        'them', () async {
      final unreachable = AuthService(
        Dio(BaseOptions(baseUrl: 'https://anchor.test'))
          ..httpClientAdapter = _FakeServer(
            () async => throw const SocketException('Connection refused'),
          ),
      );
      await expectLater(
        unreachable.getOidcConfig(),
        throwsA(isA<UnreachableFailure>()),
      );
      await expectLater(
        unreachable.getRegistrationMode(),
        throwsA(isA<UnreachableFailure>()),
      );
    });
  });

  test('deleting the only admin reads as its own failure', () {
    final failure = AuthFailure.fromResponse(
      409,
      'Make someone else an admin before deleting this account',
      error: const ServerApiError(),
    );

    expect(failure, isA<LastAdminFailure>());
  });

  group('the server’s error codes', () {
    test('a code is read even when the sentence is new', () async {
      expect(
        await _loginFailure(401, 'Wrong email or password', {
          'code': 'INVALID_CREDENTIALS',
        }),
        isA<InvalidCredentialsFailure>(),
      );
    });

    test('the provider comes from the code’s values', () async {
      final failure = await _loginFailure(403, 'Use single sign-on', {
        'code': 'PASSWORD_SIGN_IN_DISABLED',
        'params': {'provider': 'Authentik'},
      });

      expect(
        failure,
        isA<PasswordSignInDisabledFailure>().having(
          (f) => f.provider,
          'provider',
          'Authentik',
        ),
      );
    });

    test('fields the server turned down come from its field list', () async {
      final failure = await _loginFailure(
        400,
        ['email must be an email'],
        {
          'code': 'VALIDATION_FAILED',
          'fields': [
            {
              'field': 'email',
              'rules': ['isEmail'],
            },
          ],
        },
      );

      expect(
        failure,
        isA<InvalidInputFailure>().having((f) => f.fields, 'fields', ['email']),
      );
    });

    test('an unknown code falls back to the sentence', () async {
      expect(
        await _loginFailure(401, 'Invalid credentials', {
          'code': 'SOMETHING_NEW',
        }),
        isA<InvalidCredentialsFailure>(),
      );
    });
  });

  group('the server’s answers', () {
    test('a wrong password', () async {
      expect(
        await _loginFailure(401, 'Invalid credentials'),
        isA<InvalidCredentialsFailure>(),
      );
    });

    test('password sign-in turned off is not a wrong password', () async {
      final failure = await _loginFailure(
        403,
        'Email and password sign-in is turned off. Sign in with Pocket ID.',
      );

      expect(failure, isA<PasswordSignInDisabledFailure>());
      expect(
        authErrorMessageOf(failure, _english).text,
        'Email and password sign-in is turned off. Sign in with Pocket ID.',
      );
    });

    test('password sign-up turned off names the provider too', () {
      final failure = AuthFailure.fromResponse(
        403,
        'Email and password sign-up is turned off. Sign up with Pocket ID.',
        error: const ServerApiError(),
      );

      expect(
        authErrorMessageOf(failure, _english).text,
        'Email and password sign-up is turned off. Sign up with Pocket ID.',
      );
    });

    test('an account waiting for approval', () async {
      expect(
        await _loginFailure(
          403,
          'Account pending approval. Please wait for an administrator to '
          'approve your account.',
        ),
        isA<PendingApprovalFailure>(),
      );
    });

    test('an account that signs in with a provider', () async {
      expect(
        await _loginFailure(
          401,
          'This account uses OIDC authentication. Please use the OIDC login '
          'option.',
        ),
        isA<PasswordlessAccountFailure>(),
      );
    });

    test('a malformed email goes under the email field', () async {
      final failure = await _loginFailure(400, ['email must be an email']);

      expect(failure, isA<InvalidInputFailure>());
      expect(authErrorMessageOf(failure, _english), (
        text: 'Enter a valid email address.',
        field: AuthField.email,
      ));
    });

    test('a taken email goes under the email field', () async {
      try {
        await _answering(
          409,
          'User already exists',
        ).register('ada@example.com', 'long enough', 'Ada');
        fail('Signing up worked');
      } on AuthFailure catch (failure) {
        expect(failure, isA<EmailTakenFailure>());
        expect(authErrorMessageOf(failure, _english).field, AuthField.email);
      }
    });

    test('a wrong current password and a reused one are told apart', () {
      final wrong = AuthFailure.fromResponse(
        403,
        'Current password is incorrect',
        error: const ServerApiError(),
      );
      final reused = AuthFailure.fromResponse(
        400,
        'New password must be different from current password',
        error: const ServerApiError(),
      );

      expect(
        authErrorMessageOf(wrong, _english).field,
        AuthField.currentPassword,
      );
      expect(authErrorMessageOf(reused, _english).field, AuthField.newPassword);
    });

    test('anything else shows the general message for the answer', () {
      final failure = AuthFailure.fromResponse(
        500,
        null,
        error: const ServerApiError(),
      );

      expect(failure, isA<ServerFailure>());
      expect(authErrorMessageOf(failure, _english), (
        text: 'Something went wrong. Try again.',
        field: null,
      ));
    });
  });

  group('the second step of signing in', () {
    Future<AuthFailure> login(int status, Map<String, Object?> body) =>
        _failureOf(
          _answeringBody(status, body).login('ada@example.com', 'secret'),
        );

    Future<AuthFailure> verify(int status, Map<String, Object?> body) =>
        _failureOf(
          _answeringBody(
            status,
            body,
          ).loginWithTwoFactor('challenge-1', code: '123456'),
        );

    test('a login that wants a code carries the challenge', () async {
      final failure = await login(401, {
        'statusCode': 401,
        'message': 'Two-factor code required',
        'error': 'Unauthorized',
        'code': 'TWO_FACTOR_REQUIRED',
        'twoFactorRequired': true,
        'challenge': 'challenge-1',
      });

      expect(failure, isA<TwoFactorRequiredFailure>());
      expect((failure as TwoFactorRequiredFailure).challenge, 'challenge-1');
    });

    test('a 401 that asks for a code is not taken for an ended '
        'session', () async {
      final failure = await login(401, {
        'message': 'Two-factor code required',
        'code': 'TWO_FACTOR_REQUIRED',
        'challenge': 'challenge-1',
      });

      expect(failure, isNot(isA<ServerFailure>()));
      expect(
        authErrorMessageOf(failure, _english).text,
        isNot(_english.errorSignInAgain),
      );
    });

    test('a login that needs two-factor set up first', () async {
      final failure = await login(403, {
        'statusCode': 403,
        'message': 'Two-factor setup required',
        'error': 'Forbidden',
        'code': 'TWO_FACTOR_SETUP_REQUIRED',
        'twoFactorSetupRequired': true,
        'challenge': 'enroll-1',
        'methods': {'totp': true},
      });

      expect(failure, isA<TwoFactorSetupRequiredFailure>());
    });

    test('the requests carry the challenge and one kind of code', () async {
      final bodies = <Object?>[];
      final service = AuthService(
        Dio(BaseOptions(baseUrl: 'https://anchor.test'))
          ..httpClientAdapter = _FakeServer(
            () async => ResponseBody.fromString(
              jsonEncode({'access_token': 'a', 'refresh_token': 'r'}),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            ),
            onRequest: (options) => bodies.add(options.data),
          ),
      );

      await service.loginWithTwoFactor('c1', code: '123456');
      await service.loginWithTwoFactor('c1', recoveryCode: 'k7m2-9xqp');

      expect(bodies, [
        {'challenge': 'c1', 'code': '123456'},
        {'challenge': 'c1', 'recoveryCode': 'k7m2-9xqp'},
      ]);
    });

    test('a wrong code and an expired challenge are told apart', () async {
      expect(
        await verify(401, {
          'message': 'Invalid code',
          'code': 'TWO_FACTOR_CODE_INVALID',
        }),
        isA<InvalidTwoFactorCodeFailure>(),
      );
      final expired = await verify(401, {
        'message': 'Challenge expired',
        'code': 'TWO_FACTOR_CHALLENGE_EXPIRED',
      });

      expect(expired, isA<ChallengeExpiredFailure>());
      expect(
        authErrorMessageOf(expired, _english).text,
        'That sign-in took too long. Sign in again.',
      );
    });

    test('a wrong recovery code says so', () async {
      final failure = await verify(401, {
        'message': 'Invalid code',
        'code': 'TWO_FACTOR_RECOVERY_CODE_INVALID',
      });

      expect(failure, isA<InvalidRecoveryCodeFailure>());
      expect(
        authErrorMessageOf(failure, _english).text,
        'That recovery code didn’t work. Check it and try again.',
      );
    });

    test('a server that can’t check codes says so', () async {
      final failure = await login(503, {
        'message': 'Two-factor is on for this account, but …',
        'code': 'TWO_FACTOR_KEY_MISSING',
      });

      expect(failure, isA<TwoFactorUnavailableFailure>());
      expect(
        authErrorMessageOf(failure, _english).text,
        _english.authTwoFactorUnavailable,
      );
    });

    test('a refusal to turn it off and an ended setup say why', () async {
      final kept = await verify(403, {
        'message': 'Two-factor is required by your admin',
        'code': 'TWO_FACTOR_REQUIRED_BY_ADMIN',
      });
      final ended = await verify(400, {
        'message': 'Start the setup first',
        'code': 'TWO_FACTOR_SETUP_NOT_STARTED',
      });

      expect(
        authErrorMessageOf(kept, _english).text,
        'Your admin requires two-factor, so it has to stay on.',
      );
      expect(
        authErrorMessageOf(ended, _english).text,
        'That setup ended. Start it again.',
      );
    });

    test('too many wrong codes says how long to wait', () async {
      final failure = await verify(429, {
        'message': 'Too many attempts. Try again later.',
        'code': 'TWO_FACTOR_LOCKED',
        'params': {'retryAfterSeconds': 600},
      });

      expect(failure, isA<TwoFactorLockedFailure>());
      expect(
        (failure as TwoFactorLockedFailure).retryAfter,
        const Duration(minutes: 10),
      );
      expect(
        authErrorMessageOf(failure, _english).text,
        'Too many wrong codes. Try again in 10 minutes.',
      );
    });

    test('a wait is rounded up to whole minutes', () {
      expect(lockMinutes(const Duration(seconds: 1)), 1);
      expect(lockMinutes(const Duration(seconds: 61)), 2);
      expect(lockMinutes(Duration.zero), 1);
      expect(
        _english.authCodeLocked(1),
        'Too many wrong codes. Try again in 1 minute.',
      );
      expect(
        _english.authCodeLocked(10),
        'Too many wrong codes. Try again in 10 minutes.',
      );
    });

    test('bodies from older or other servers fall back to the usual '
        'failures', () async {
      // A challenge without the code, and the code without a challenge.
      expect(
        await login(401, {'message': 'Invalid credentials', 'challenge': 'x'}),
        isA<InvalidCredentialsFailure>(),
      );
      expect(
        await login(401, {
          'message': 'Two-factor code required',
          'twoFactorRequired': true,
          'challenge': 'x',
        }),
        isA<ServerFailure>(),
      );
      expect(
        await login(401, {
          'message': 'Two-factor code required',
          'code': 'TWO_FACTOR_REQUIRED',
        }),
        isA<ServerFailure>(),
      );
      // A rate limit that isn't about codes.
      expect(
        await login(429, {'message': 'ThrottlerException: Too Many Requests'}),
        isA<ServerFailure>(),
      );
      expect(
        await login(429, {
          'message': 'Slow down',
          'params': {'retryAfterSeconds': 30},
        }),
        isA<ServerFailure>(),
      );
      expect(await login(500, {'message': 'Oops'}), isA<ServerFailure>());
    });

    test('a body that is not an object is a plain server failure', () async {
      final service = AuthService(
        Dio(BaseOptions(baseUrl: 'https://anchor.test'))
          ..httpClientAdapter = _FakeServer(
            () async => ResponseBody.fromString(
              'Unauthorized',
              401,
              headers: {
                Headers.contentTypeHeader: [Headers.textPlainContentType],
              },
            ),
          ),
      );

      expect(
        await _failureOf(service.login('ada@example.com', 'secret')),
        isA<ServerFailure>(),
      );
    });
  });

  test('no connection reads as an unreachable server', () {
    final failure = authFailureOf(
      DioException(
        requestOptions: RequestOptions(path: '/api/auth/login'),
        type: DioExceptionType.connectionError,
      ),
    );

    expect(failure, isA<UnreachableFailure>());
    expect(authErrorMessageOf(failure, _english).field, isNull);
  });
}
