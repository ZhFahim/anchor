import 'dart:convert';
import 'dart:typed_data';

import 'package:anchor/features/auth/domain/auth_failure.dart';
import 'package:anchor/features/two_factor/data/two_factor_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeServer implements HttpClientAdapter {
  _FakeServer(this.status, this.body);

  final int status;
  final Map<String, Object?> body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  void close({bool force = false}) {}
}

TwoFactorService _answering(int status, Map<String, Object?> body) =>
    TwoFactorService(
      Dio(BaseOptions(baseUrl: 'https://anchor.test'))
        ..httpClientAdapter = _FakeServer(status, body),
    );

void main() {
  test('a server from before two-factor offers none', () async {
    final status = await _answering(404, {
      'statusCode': 404,
      'message': 'Cannot GET /api/auth/2fa',
    }).status();

    expect(status.isAvailable, isFalse);
    expect(status.totp.isEnabled, isFalse);
  });

  test('reads whether two-factor may be turned off', () async {
    final status = await _answering(200, {
      'available': {'totp': true},
      'policy': 'everyone',
      'required': false,
      'canTurnOff': false,
      'totp': {'enabled': true, 'recoveryCodesRemaining': 9},
    }).status();

    expect(status.isAvailable, isTrue);
    expect(status.canTurnOff, isFalse);
    expect(status.totp.recoveryCodesRemaining, 9);
  });

  test('other failures still throw', () async {
    await expectLater(
      _answering(500, {'statusCode': 500, 'message': 'Server error'}).status(),
      throwsA(isA<AuthFailure>()),
    );
  });
}
