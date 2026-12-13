import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/widgets/app_buttons.dart';
import 'package:anchor/core/widgets/code_boxes.dart';
import 'package:anchor/core/widgets/form_page.dart';
import 'package:anchor/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _textMenu = MethodChannel('anchor/text_menu');

void main() {
  testWidgets('a long press pastes a copied code', (tester) async {
    final menus = <Map<Object?, Object?>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_textMenu, (
      call,
    ) async {
      if (call.method == 'show') {
        menus.add(call.arguments! as Map<Object?, Object?>);
      }
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _textMenu,
        null,
      ),
    );
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => switch (call.method) {
        'Clipboard.getData' => {'text': '123 456'},
        'Clipboard.hasStrings' => {'value': true},
        _ => null,
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);
    final changes = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: CodeBoxes(
              controller: controller,
              focusNode: focusNode,
              semanticLabel: 'Code',
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    );

    await tester.longPress(find.byType(CodeBoxes));
    await tester.pumpAndSettle();
    final kinds = [
      for (final item in menus.last['items']! as List<Object?>)
        (item! as Map<Object?, Object?>)['kind'],
    ];
    expect(kinds, contains('paste'));
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      _textMenu.name,
      _textMenu.codec.encodeMethodCall(
        MethodCall('onItemClicked', {
          'menuId': menus.last['menuId'],
          'index': kinds.indexOf('paste'),
        }),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();

    expect(controller.text, '123456');
    expect(changes.last, '123456');
  });

  testWidgets('a tap keeps typing at the end', (tester) async {
    final controller = TextEditingController(text: '12');
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: CodeBoxes(
              controller: controller,
              focusNode: focusNode,
              semanticLabel: 'Code',
            ),
          ),
        ),
      ),
    );

    // Over the first box, where the hidden text starts.
    await tester.tapAt(
      tester.getTopLeft(find.byType(CodeBoxes)) + const Offset(8, 8),
    );
    await tester.pump();

    expect(controller.selection, const TextSelection.collapsed(offset: 2));
  });

  testWidgets('the focused boxes stay clear of the button over the keyboard', (
    tester,
  ) async {
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    final controller = TextEditingController();
    final focusNode = FocusNode();
    addTearDown(controller.dispose);
    addTearDown(focusNode.dispose);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: FormPage(
            title: 'Set up',
            bottomBar: AppButton(label: 'Turn on', onPressed: () {}),
            children: [
              const SizedBox(height: 250),
              CodeBoxes(
                controller: controller,
                focusNode: focusNode,
                semanticLabel: 'Code',
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
    final boxes = find.byType(CodeBoxes, skipOffstage: false);
    final button = tester.getRect(find.byType(AppButton));
    expect(tester.getRect(boxes).bottom, greaterThan(button.top));

    focusNode.requestFocus();
    await tester.pumpAndSettle();

    expect(
      tester.getRect(boxes).bottom,
      lessThanOrEqualTo(tester.getRect(find.byType(AppButton)).top),
    );
  });
}
