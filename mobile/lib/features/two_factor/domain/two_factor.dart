const recoveryCodeCount = 10;

const fewRecoveryCodes = 3;

class TwoFactorStatus {
  const TwoFactorStatus({
    required this.isAvailable,
    required this.isRequired,
    required this.totp,
    this.canTurnOff = true,
  });

  factory TwoFactorStatus.fromJson(Map<String, dynamic> json) {
    final available = json['available'];
    final totp = json['totp'];
    return TwoFactorStatus(
      isAvailable: available is Map && available['totp'] == true,
      isRequired: json['required'] == true,
      // Servers from before the field let anyone try.
      canTurnOff: json['canTurnOff'] != false,
      totp: TotpStatus.fromJson(totp is Map<String, dynamic> ? totp : const {}),
    );
  }

  final bool isAvailable;

  /// The admin requires two-factor of this person, who hasn't turned it on.
  final bool isRequired;

  /// False while the admin requires two-factor of this person.
  final bool canTurnOff;
  final TotpStatus totp;
}

class TotpStatus {
  const TotpStatus({
    required this.isEnabled,
    this.enabledAt,
    this.lastUsedAt,
    this.recoveryCodesRemaining = 0,
  });

  factory TotpStatus.fromJson(Map<String, dynamic> json) => TotpStatus(
    isEnabled: json['enabled'] == true,
    enabledAt: _dateOf(json['enabledAt']),
    lastUsedAt: _dateOf(json['lastUsedAt']),
    recoveryCodesRemaining: switch (json['recoveryCodesRemaining']) {
      final int count => count,
      _ => 0,
    },
  );

  final bool isEnabled;
  final DateTime? enabledAt;
  final DateTime? lastUsedAt;
  final int recoveryCodesRemaining;
}

DateTime? _dateOf(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toLocal() : null;

class TotpSetup {
  const TotpSetup({required this.secret, required this.otpauthUri});

  factory TotpSetup.fromJson(Map<String, dynamic> json) => TotpSetup(
    secret: json['secret'] as String,
    otpauthUri: json['otpauthUri'] as String,
  );

  final String secret;
  final String otpauthUri;

  /// The key in groups of four, four groups to a line: "JBSWY3DPEHPK3PXP"
  /// as "JBSW Y3DP EHPK 3PXP".
  String get groupedSecret {
    final groups = [
      for (final match in RegExp('.{1,4}').allMatches(secret)) match[0]!,
    ];
    return [
      for (var i = 0; i < groups.length; i += 4)
        groups.skip(i).take(4).join(' '),
    ].join('\n');
  }
}

sealed class TwoFactorTask {
  const TwoFactorTask();
}

final class SetUpTwoFactor extends TwoFactorTask {
  const SetUpTwoFactor();
}

final class ReplaceAuthenticator extends TwoFactorTask {
  const ReplaceAuthenticator();
}

final class TurnOffTwoFactor extends TwoFactorTask {
  const TurnOffTwoFactor();
}

final class NewRecoveryCodes extends TwoFactorTask {
  const NewRecoveryCodes();
}

final class EnrollTwoFactor extends TwoFactorTask {
  const EnrollTwoFactor(this.challenge);

  final String challenge;
}
