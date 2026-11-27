// ignore_for_file: deprecated_member_use
import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/theme/legacy_material_bridge.dart';
import 'package:anchor/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pumpApp(
    WidgetTester tester,
    Widget home, {
    ThemeData? theme,
    Locale locale = const Locale('en'),
  }) => tester.pumpWidget(
    MaterialApp(
      theme: theme,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        ...appLocalizationsDelegates,
        FlutterQuillLocalizations.delegate,
      ],
      builder: (context, child) => LegacyMaterialBridge(child: child!),
      home: home,
    ),
  );

  BuildContext homeContext(WidgetTester tester) =>
      tester.element(find.byKey(const ValueKey('home')));

  for (final (name, build) in [
    ('light', AppTheme.light),
    ('dark', AppTheme.dark),
  ]) {
    testWidgets('$name: SDK Material widgets get the app theme', (
      tester,
    ) async {
      final theme = build();
      await pumpApp(
        tester,
        const SizedBox(key: ValueKey('home')),
        theme: theme,
      );
      final legacyTheme = legacy.Theme.of(homeContext(tester));
      expect(legacyTheme.platform, theme.platform);
      expect(legacyTheme.brightness, theme.brightness);
      expect(legacyTheme.colorScheme.primary, theme.colorScheme.primary);
      expect(legacyTheme.colorScheme.surface, theme.colorScheme.surface);
      expect(legacyTheme.colorScheme.onSurface, theme.colorScheme.onSurface);
      expect(
        legacyTheme.textTheme.bodyLarge?.fontFamily,
        theme.textTheme.bodyLarge?.fontFamily,
      );
      expect(
        legacyTheme.textTheme.bodyLarge?.color,
        theme.textTheme.bodyLarge?.color,
      );
      expect(
        legacyTheme.textSelectionTheme.cursorColor,
        theme.textSelectionTheme.cursorColor,
      );
      expect(
        legacyTheme.textSelectionTheme.selectionColor,
        theme.textSelectionTheme.selectionColor,
      );
      expect(
        legacyTheme.textSelectionTheme.selectionHandleColor,
        theme.textSelectionTheme.selectionHandleColor,
      );
      expect(
        legacyTheme.cupertinoOverrideTheme?.primaryColor,
        theme.cupertinoOverrideTheme?.primaryColor,
      );
    });
  }

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('the editor cursor and selection use the app colors on '
        '${platform.name}', (tester) async {
      final theme = AppTheme.light().copyWith(platform: platform);
      final controller = QuillController.basic();
      addTearDown(controller.dispose);
      await pumpApp(
        tester,
        Material(child: QuillEditor.basic(controller: controller)),
        theme: theme,
      );
      final config = tester
          .widget<QuillRawEditor>(find.byType(QuillRawEditor))
          .config;
      expect(config.cursorStyle.color, theme.textSelectionTheme.cursorColor);
      expect(config.selectionColor, theme.textSelectionTheme.selectionColor);
    });
  }

  testWidgets(
    'the editor copy menu is in the app language',
    (tester) async {
      final controller = QuillController(
        document: Document()..insert(0, 'Pack the umbrella'),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(controller.dispose);
      await pumpApp(
        tester,
        Material(child: QuillEditor.basic(controller: controller)),
        theme: AppTheme.light().copyWith(platform: defaultTargetPlatform),
        locale: const Locale('de'),
      );
      await tester.tapAt(
        tester.getTopLeft(find.byType(QuillRawEditor)) + const Offset(12, 8),
      );
      await tester.pump(kDoubleTapTimeout);
      controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 4),
        ChangeSource.local,
      );
      await tester.pump();
      expect(
        tester
            .state<QuillRawEditorState>(find.byType(QuillRawEditor))
            .showToolbar(),
        isTrue,
      );
      await tester.pumpAndSettle();
      expect(find.text('Kopieren'), findsOneWidget);
      expect(find.text('Copy'), findsNothing);
      await tester.pump(kDoubleTapTimeout);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('Material text from both libraries follows the app language', (
    tester,
  ) async {
    await pumpApp(
      tester,
      const SizedBox(key: ValueKey('home')),
      locale: const Locale('de'),
    );
    final context = homeContext(tester);
    expect(
      legacy.MaterialLocalizations.of(context).copyButtonLabel,
      'Kopieren',
    );
    expect(MaterialLocalizations.of(context).copyButtonLabel, 'Kopieren');
  });
}
