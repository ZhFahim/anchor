import 'dart:async';

import 'package:anchor/app/router/app_routes.dart';
import 'package:anchor/core/network/connectivity_provider.dart';
import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/widgets/app_buttons.dart';
import 'package:anchor/features/auth/domain/auth_failure.dart';
import 'package:anchor/features/auth/domain/user.dart';
import 'package:anchor/features/auth/presentation/auth_controller.dart';
import 'package:anchor/features/two_factor/data/two_factor_repository.dart';
import 'package:anchor/features/two_factor/domain/two_factor.dart';
import 'package:anchor/features/two_factor/presentation/two_factor_flow_screen.dart';
import 'package:anchor/features/two_factor/presentation/two_factor_settings_screen.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const _setup = TotpSetup(
  secret: 'JBSWY3DPEHPK3PXP',
  otpauthUri: 'otpauth://totp/Anchor:ada@example.com?secret=JBSWY3DPEHPK3PXP',
);
const _codes = ['aaaaa-bbbbb', 'ccccc-ddddd'];

class _Server extends Fake implements TwoFactorRepository {
  _Server({
    this.isOn = false,
    this.wrongPassword = false,
    this.canTurnOff = true,
    this.codesLeft = 8,
  });

  bool isOn;
  final int codesLeft;
  bool wrongPassword;
  final bool canTurnOff;

  /// Holds the setup's answer back until it completes.
  Completer<void>? hold;
  final calls = <String>[];

  @override
  Future<TwoFactorStatus> status() async => TwoFactorStatus(
    isAvailable: true,
    isRequired: false,
    canTurnOff: canTurnOff,
    totp: TotpStatus(
      isEnabled: isOn,
      enabledAt: isOn ? DateTime(2026, 9, 22) : null,
      lastUsedAt: isOn ? DateTime.now() : null,
      recoveryCodesRemaining: isOn ? codesLeft : 0,
    ),
  );

  @override
  Future<TotpSetup> setup({
    required String password,
    String? code,
    String? recoveryCode,
  }) async {
    calls.add('setup $password ${code ?? recoveryCode ?? '-'}');
    await hold?.future;
    if (wrongPassword) throw const WrongCurrentPasswordFailure();
    return _setup;
  }

  @override
  Future<List<String>> enable(String code) async {
    calls.add('enable $code');
    isOn = true;
    return _codes;
  }

  @override
  Future<void> disable({
    required String password,
    String? code,
    String? recoveryCode,
  }) async {
    calls.add('disable $password ${code ?? recoveryCode}');
    isOn = false;
  }

  @override
  Future<TotpSetup> enrollSetup(String challenge) async {
    calls.add('enroll setup $challenge');
    return _setup;
  }

  @override
  Future<({List<String> codes, Map<String, dynamic> session})> enrollEnable(
    String challenge,
    String code,
  ) async {
    calls.add('enroll enable $challenge $code');
    return (codes: _codes, session: <String, dynamic>{'access_token': 'a'});
  }
}

class _Account extends AuthController {
  final sessions = <Map<String, dynamic>>[];

  @override
  Future<User?> build() async => null;

  @override
  Future<void> completeSignIn(Map<String, dynamic> session) async =>
      sessions.add(session);
}

Future<void> _pump(
  WidgetTester tester,
  _Server server, {
  _Account? account,
  String initialLocation = AppRoutes.twoFactor,
  Object? extra,
}) async {
  final router = GoRouter(
    initialLocation: initialLocation,
    initialExtra: extra,
    routes: [
      GoRoute(path: '/', builder: (context, state) => const SizedBox()),
      GoRoute(
        path: AppRoutes.twoFactor,
        builder: (context, state) => const TwoFactorSettingsScreen(),
        routes: [
          GoRoute(
            path: 'change',
            builder: (context, state) =>
                TwoFactorFlowScreen(task: state.extra! as TwoFactorTask),
          ),
        ],
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        isOnlineProvider.overrideWithValue(true),
        twoFactorRepositoryProvider.overrideWithValue(server),
        authControllerProvider.overrideWith(() => account ?? _Account()),
      ],
      child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

bool _isEnabled(WidgetTester tester, String label) =>
    tester.widget<AppButton>(find.widgetWithText(AppButton, label)).onPressed !=
    null;

final _passwordField = find.byWidgetPredicate(
  (widget) => widget is TextField && widget.obscureText,
);

Future<void> _typePassword(WidgetTester tester, String text) async {
  await tester.enterText(_passwordField, text);
  await tester.pump();
}

/// The six code boxes take their typing in one hidden field.
Future<void> _typeCode(WidgetTester tester, String code) async {
  await tester.enterText(
    find.byWidgetPredicate((w) => w is TextField && w.maxLength == 6),
    code,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Settings shows it off, with Set up', (tester) async {
    await _pump(tester, _Server());

    expect(find.text('Two-factor authentication'), findsWidgets);
    expect(find.text('Authenticator app'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('Set up'), findsOneWidget);
    expect(find.text('Turn off two-factor'), findsNothing);
  });

  testWidgets('Settings shows it on, with its codes and the changes', (
    tester,
  ) async {
    await _pump(tester, _Server(isOn: true));

    expect(find.text('On'), findsOneWidget);
    expect(find.textContaining('Turned on Sep 22'), findsOneWidget);
    expect(find.textContaining('Last used today'), findsOneWidget);
    expect(find.text('8 of 10 left'), findsOneWidget);
    expect(find.text('Replace authenticator app'), findsOneWidget);
    expect(find.text('Get new recovery codes'), findsOneWidget);
    expect(find.text('Turn off two-factor'), findsOneWidget);
    expect(find.text('Set up'), findsNothing);
  });

  testWidgets('setting it up goes password, app, codes, then back', (
    tester,
  ) async {
    final server = _Server();
    await _pump(tester, server);

    await tester.tap(find.text('Set up'));
    await tester.pumpAndSettle();
    expect(find.text('Turn on two-factor'), findsWidgets);
    expect(_isEnabled(tester, 'Continue'), isFalse);

    await _typePassword(tester, 'secret');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text('Open authenticator app'), findsOneWidget);
    expect(find.text('JBSW Y3DP EHPK 3PXP'), findsOneWidget);
    expect(
      find.text('Turning this on signs you out on all other devices.'),
      findsOneWidget,
    );

    // A whole code sends itself.
    await _typeCode(tester, '123456');
    expect(server.calls, ['setup secret -', 'enable 123456']);
    expect(find.text('Save your recovery codes'), findsWidgets);
    expect(find.text('aaaaa-bbbbb'), findsOneWidget);
    expect(_isEnabled(tester, 'Done'), isFalse);

    await tester.tap(find.text('I’ve saved these codes somewhere safe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('On'), findsOneWidget);
  });

  testWidgets('a wrong password empties the password and keeps the code', (
    tester,
  ) async {
    final server = _Server(isOn: true, wrongPassword: true);
    await _pump(tester, server);

    await tester.tap(find.text('Replace authenticator app'));
    await tester.pumpAndSettle();
    await _typePassword(tester, 'wrong');
    await _typeCode(tester, '123456');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(server.calls, ['setup wrong 123456']);
    expect(tester.widget<TextField>(_passwordField).controller!.text, isEmpty);
    expect(
      tester
          .widget<TextField>(
            find.byWidgetPredicate((w) => w is TextField && w.maxLength == 6),
          )
          .controller!
          .text,
      '123456',
    );
  });

  testWidgets('turning it off takes the password and a code', (tester) async {
    final server = _Server(isOn: true);
    await _pump(tester, server);

    await tester.tap(find.text('Turn off two-factor'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'You’ll sign in with just your password. Your recovery codes will '
        'stop working.',
      ),
      findsOneWidget,
    );
    await _typePassword(tester, 'secret');
    await _typeCode(tester, '654321');
    await tester.tap(find.widgetWithText(AppButton, 'Turn off two-factor'));
    // The message, while it shows: settling waits it out.
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Two-factor turned off'), findsOneWidget);
    await tester.pumpAndSettle();

    expect(server.calls, ['disable secret 654321']);
    expect(find.text('Off'), findsOneWidget);
  });

  testWidgets('a setup an admin requires starts at the app and signs in '
      'once the codes are saved', (tester) async {
    final server = _Server();
    final account = _Account();
    await _pump(
      tester,
      server,
      account: account,
      initialLocation: AppRoutes.twoFactorFlow,
      extra: const EnrollTwoFactor('enroll-1'),
    );

    expect(_passwordField, findsNothing);
    expect(
      find.text('Turning this on signs you out on all other devices.'),
      findsNothing,
    );
    await _typeCode(tester, '123456');
    expect(server.calls, [
      'enroll setup enroll-1',
      'enroll enable enroll-1 123456',
    ]);
    expect(account.sessions, isEmpty);

    await tester.tap(find.text('I’ve saved these codes somewhere safe'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(account.sessions, [
      {'access_token': 'a'},
    ]);
  });

  testWidgets('the codes left turn amber at three', (tester) async {
    Color colorOf(String text) =>
        tester.widget<Text>(find.text(text)).style!.color!;

    await _pump(tester, _Server(isOn: true, codesLeft: 4));
    final muted = colorOf('4 of 10 left');

    await _pump(tester, _Server(isOn: true, codesLeft: 3));
    expect(colorOf('3 of 10 left'), isNot(muted));
  });

  test('the key reads in groups of four, four to a line', () {
    expect(
      const TotpSetup(secret: 'JBSWY3DPEHPK3PXP', otpauthUri: '').groupedSecret,
      'JBSW Y3DP EHPK 3PXP',
    );
    expect(
      const TotpSetup(
        secret: 'KIT3LRALQUXPVMVXWJUGF57OHT3JAB3Z',
        otpauthUri: '',
      ).groupedSecret,
      'KIT3 LRAL QUXP VMVX\nWJUG F57O HT3J AB3Z',
    );
  });

  testWidgets('Turn off is left out while the admin requires two-factor', (
    tester,
  ) async {
    await _pump(tester, _Server(isOn: true, canTurnOff: false));

    expect(find.text('Replace authenticator app'), findsOneWidget);
    expect(find.text('Turn off two-factor'), findsNothing);
  });

  testWidgets('replacing the app says the old codes stopped working', (
    tester,
  ) async {
    final server = _Server(isOn: true);
    await _pump(tester, server);

    await tester.tap(find.text('Replace authenticator app'));
    await tester.pumpAndSettle();
    await _typePassword(tester, 'secret');
    await _typeCode(tester, '123456');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await _typeCode(tester, '654321');

    expect(
      find.textContaining('These replace your old codes.'),
      findsOneWidget,
    );
  });

  testWidgets('back waits while a request runs', (tester) async {
    final server = _Server()..hold = Completer<void>();
    await _pump(tester, server);

    await tester.tap(find.text('Set up'));
    await tester.pumpAndSettle();
    await _typePassword(tester, 'secret');
    await tester.tap(find.text('Continue'));
    await tester.pump();

    // The system back, while the server hasn't answered.
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Turn on two-factor'), findsWidgets);

    server.hold!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Open authenticator app'), findsOneWidget);
  });
}
