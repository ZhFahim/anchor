import '../../../core/network/api_error.dart';

sealed class AuthFailure implements Exception {
  const AuthFailure();

  /// [message] is a sentence, or a list for fields the server turned down.
  /// [challenge] comes with the answers that ask for a second sign-in step.
  /// [error] stands for any answer not matched here.
  factory AuthFailure.fromResponse(
    int? status,
    Object? message, {
    required ApiError error,
    String? code,
    Map<String, Object?> params = const {},
    List<String>? fields,
    String? challenge,
  }) {
    final byCode = _fromCode(code, params, fields, challenge);
    if (byCode != null) return byCode;
    if (status == 400 && message is List) {
      return InvalidInputFailure([
        for (final item in message) '$item'.split(' ').first,
      ]);
    }
    final serverMessage = message is String ? message : null;
    return switch ((status, serverMessage)) {
      (401, 'Invalid credentials') => const InvalidCredentialsFailure(),
      (401, final text?) when text.startsWith('This account uses OIDC') =>
        const PasswordlessAccountFailure(),
      (401 || 403, final text?) when text.startsWith('Account pending') =>
        const PendingApprovalFailure(),
      (403, final text?) when text.startsWith('Email and password sign-') =>
        PasswordSignInDisabledFailure(
          provider: _providerPattern.firstMatch(text)?.group(1),
          isSignUp: text.startsWith('Email and password sign-up'),
        ),
      (403, 'Registration is disabled') => const RegistrationClosedFailure(),
      (403, 'Current password is incorrect') =>
        const WrongCurrentPasswordFailure(),
      (400, 'New password must be different from current password') =>
        const SamePasswordFailure(),
      (409, 'User already exists') => const EmailTakenFailure(),
      (409, final text?) when text.startsWith('Make someone else an admin') =>
        const LastAdminFailure(),
      _ => ServerFailure(error),
    };
  }
}

AuthFailure? _fromCode(
  String? code,
  Map<String, Object?> params,
  List<String>? fields,
  String? challenge,
) => switch (code) {
  'INVALID_CREDENTIALS' => const InvalidCredentialsFailure(),
  'OIDC_ACCOUNT' => const PasswordlessAccountFailure(),
  'ACCOUNT_PENDING' => const PendingApprovalFailure(),
  'PASSWORD_SIGN_IN_DISABLED' ||
  'PASSWORD_SIGN_UP_DISABLED' => PasswordSignInDisabledFailure(
    provider: params['provider'] as String?,
    isSignUp: code == 'PASSWORD_SIGN_UP_DISABLED',
  ),
  'REGISTRATION_DISABLED' => const RegistrationClosedFailure(),
  'CURRENT_PASSWORD_INCORRECT' => const WrongCurrentPasswordFailure(),
  'PASSWORD_UNCHANGED' => const SamePasswordFailure(),
  'USER_EXISTS' => const EmailTakenFailure(),
  'LAST_ADMIN' => const LastAdminFailure(),
  'VALIDATION_FAILED' when fields != null => InvalidInputFailure(fields),
  'TWO_FACTOR_REQUIRED' when challenge != null && challenge.isNotEmpty =>
    TwoFactorRequiredFailure(challenge),
  'TWO_FACTOR_SETUP_REQUIRED' when challenge != null && challenge.isNotEmpty =>
    TwoFactorSetupRequiredFailure(challenge),
  'OIDC_EMAIL_UNVERIFIED' => const ProviderEmailUnverifiedFailure(),
  'EMAIL_LINKED_ELSEWHERE' => const EmailLinkedElsewhereFailure(),
  'TWO_FACTOR_CODE_INVALID' => const InvalidTwoFactorCodeFailure(),
  'TWO_FACTOR_RECOVERY_CODE_INVALID' => const InvalidRecoveryCodeFailure(),
  'TWO_FACTOR_CHALLENGE_EXPIRED' => const ChallengeExpiredFailure(),
  'TWO_FACTOR_LOCKED' => TwoFactorLockedFailure(
    _secondsOf(params['retryAfterSeconds']),
  ),
  'TWO_FACTOR_UNAVAILABLE' ||
  'TWO_FACTOR_KEY_MISSING' => const TwoFactorUnavailableFailure(),
  'TWO_FACTOR_REQUIRED_BY_ADMIN' => const TwoFactorRequiredByAdminFailure(),
  'TWO_FACTOR_SETUP_NOT_STARTED' => const TwoFactorSetupEndedFailure(),
  'OIDC_PROVIDER_ERROR' => ProviderSignInFailure(_textOf(params['detail'])),
  'OIDC_SIGN_IN_FAILED' ||
  'OIDC_MISCONFIGURED' => const ProviderSignInFailure(),
  _ => null,
};

String? _textOf(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

Duration _secondsOf(Object? value) => Duration(
  seconds: value is num && value.isFinite && value > 0 ? value.ceil() : 0,
);

/// The server ends with "Sign in with Pocket ID." or "Sign up with …".
final _providerPattern = RegExp(r'with (.+)\.$');

final class InvalidCredentialsFailure extends AuthFailure {
  const InvalidCredentialsFailure();
}

final class PasswordlessAccountFailure extends AuthFailure {
  const PasswordlessAccountFailure();
}

final class PendingApprovalFailure extends AuthFailure {
  const PendingApprovalFailure();
}

final class PasswordSignInDisabledFailure extends AuthFailure {
  const PasswordSignInDisabledFailure({this.provider, this.isSignUp = false});

  /// Null when the server's answer doesn't name it.
  final String? provider;
  final bool isSignUp;
}

final class RegistrationClosedFailure extends AuthFailure {
  const RegistrationClosedFailure();
}

final class EmailTakenFailure extends AuthFailure {
  const EmailTakenFailure();
}

final class LastAdminFailure extends AuthFailure {
  const LastAdminFailure();
}

final class WrongCurrentPasswordFailure extends AuthFailure {
  const WrongCurrentPasswordFailure();
}

final class SamePasswordFailure extends AuthFailure {
  const SamePasswordFailure();
}

/// [fields] are the server's field names, like `email` or `newPassword`.
final class InvalidInputFailure extends AuthFailure {
  const InvalidInputFailure(this.fields);

  final List<String> fields;
}

/// The [challenge] stays in memory only.
final class TwoFactorRequiredFailure extends AuthFailure {
  const TwoFactorRequiredFailure(this.challenge);

  final String challenge;
}

final class TwoFactorSetupRequiredFailure extends AuthFailure {
  const TwoFactorSetupRequiredFailure(this.challenge);

  final String challenge;
}

bool isTwoFactorStep(Object error) =>
    error is TwoFactorRequiredFailure || error is TwoFactorSetupRequiredFailure;

final class ProviderEmailUnverifiedFailure extends AuthFailure {
  const ProviderEmailUnverifiedFailure();
}

final class EmailLinkedElsewhereFailure extends AuthFailure {
  const EmailLinkedElsewhereFailure();
}

final class InvalidTwoFactorCodeFailure extends AuthFailure {
  const InvalidTwoFactorCodeFailure();
}

final class InvalidRecoveryCodeFailure extends AuthFailure {
  const InvalidRecoveryCodeFailure();
}

final class TwoFactorRequiredByAdminFailure extends AuthFailure {
  const TwoFactorRequiredByAdminFailure();
}

/// The key being set up is gone, so the setup starts over.
final class TwoFactorSetupEndedFailure extends AuthFailure {
  const TwoFactorSetupEndedFailure();
}

/// The account has two-factor, but the server can't check codes right now.
final class TwoFactorUnavailableFailure extends AuthFailure {
  const TwoFactorUnavailableFailure();
}

final class ChallengeExpiredFailure extends AuthFailure {
  const ChallengeExpiredFailure();
}

final class TwoFactorLockedFailure extends AuthFailure {
  const TwoFactorLockedFailure(this.retryAfter);

  final Duration retryAfter;
}

final class UnreachableFailure extends AuthFailure {
  const UnreachableFailure();
}

final class ProviderNotSetUpFailure extends AuthFailure {
  const ProviderNotSetUpFailure();
}

final class ProviderSignInFailure extends AuthFailure {
  const ProviderSignInFailure([this.detail]);

  final String? detail;
}

final class ServerFailure extends AuthFailure {
  const ServerFailure(this.error);

  final ApiError error;
}
