import 'package:anchor/core/text_menu/android_text_menu.dart';
import 'package:anchor/core/text_menu/text_menu_builder.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _channel = MethodChannel('anchor/text_menu');
const _text = 'Call +1 650 253 0000 today';

/// Records what the app sends to Android's menu, and plays its answers.
class _AndroidMenu {
  _AndroidMenu(this.tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (
      call,
    ) async {
      calls.add(call);
      return null;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        _channel,
        null,
      ),
    );
  }

  final WidgetTester tester;
  final calls = <MethodCall>[];

  Map<Object?, Object?> get lastShow =>
      calls.lastWhere((call) => call.method == 'show').arguments
          as Map<Object?, Object?>;

  List<String> get kinds => [
    for (final item in lastShow['items']! as List<Object?>)
      (item! as Map<Object?, Object?>)['kind']! as String,
  ];

  List<String> get titles => [
    for (final item in lastShow['items']! as List<Object?>)
      (item! as Map<Object?, Object?>)['title']! as String,
  ];

  Future<void> answer(String method, Map<String, Object?> args) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(
        MethodCall(method, {'menuId': lastShow['menuId'], ...args}),
      ),
      (_) {},
    );
    await tester.pump();
  }
}

Future<TextEditingController> pumpField(
  WidgetTester tester, {
  bool isPassword = false,
  bool hasAppleMenu = false,
}) async {
  final controller = TextEditingController(text: _text);
  addTearDown(controller.dispose);
  await tester.pumpWidget(
    MaterialApp(
      // iOS 16 and later report this.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(supportsShowingSystemContextMenu: hasAppleMenu),
        child: child!,
      ),
      home: Scaffold(
        body: Center(
          child: TextField(
            controller: controller,
            obscureText: isPassword,
            contextMenuBuilder: textMenuBuilder,
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.byType(TextField));
  await tester.pump(kDoubleTapTimeout);
  return controller;
}

EditableTextState editableOf(WidgetTester tester) =>
    tester.state<EditableTextState>(find.byType(EditableText));

/// Selects as a gesture would and opens the menu.
Future<void> select(
  WidgetTester tester,
  TextEditingController controller,
  TextSelection selection,
) async {
  controller.selection = selection;
  await tester.pump();
  expect(editableOf(tester).showToolbar(), isTrue);
  await tester.pump();
}

TextSelection wordAt(String word) {
  final start = _text.indexOf(word);
  return TextSelection(baseOffset: start, extentOffset: start + word.length);
}

void main() {
  group('Android', () {
    const android = TargetPlatformVariant({TargetPlatform.android});

    testWidgets(
      "a text field shows Android's own menu with the field's items",
      (tester) async {
        final menu = _AndroidMenu(tester);
        final controller = await pumpField(tester);

        await select(tester, controller, wordAt('today'));

        expect(find.byType(AndroidTextMenu), findsOneWidget);
        expect(menu.kinds, containsAllInOrder(['cut', 'copy', 'share']));
        expect(menu.titles, containsAllInOrder(['Cut', 'Copy', 'Share']));
        expect(menu.lastShow['context'], _text);
        expect(menu.lastShow['contextStart'], _text.indexOf('today'));

        editableOf(tester).hideToolbar();
        await tester.pump();
        expect(menu.calls.last.method, 'hide');
      },
      variant: android,
    );

    testWidgets(
      'an empty field with nothing to paste opens no menu to hold Back',
      (tester) async {
        final menu = _AndroidMenu(tester);
        final controller = await pumpField(tester);
        controller.clear();
        await tester.pump();

        await select(
          tester,
          controller,
          const TextSelection.collapsed(offset: 0),
        );

        expect(find.byType(AndroidTextMenu), findsOneWidget);
        expect(menu.calls.where((call) => call.method == 'show'), isEmpty);
      },
      variant: android,
    );

    testWidgets("a tap on one of Android's items runs it", (tester) async {
      final menu = _AndroidMenu(tester);
      final copied = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') copied.add(call.arguments);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final controller = await pumpField(tester);
      await select(tester, controller, wordAt('today'));

      await menu.answer('onItemClicked', {'index': menu.kinds.indexOf('copy')});

      expect(copied, [
        {'text': 'today'},
      ]);
    }, variant: android);

    testWidgets(
      'Android widens a new one-word selection, never one a handle moved',
      (tester) async {
        final menu = _AndroidMenu(tester);
        final controller = await pumpField(tester);

        await select(tester, controller, wordAt('650'));
        expect(menu.lastShow['shouldSuggest'], isTrue);

        final phone = wordAt('+1 650 253 0000');
        await menu.answer('onSmartSelection', {
          'start': phone.start,
          'end': phone.end,
        });
        expect(controller.selection, phone);
        expect(menu.lastShow['shouldSuggest'], isFalse);
        expect(menu.lastShow['contextStart'], phone.start);

        // A handle drag hides the menu and shows it again when it ends. Its
        // other end stays, here at the start of the number.
        editableOf(tester).hideToolbar(false);
        await tester.pump();
        await select(tester, controller, wordAt('+1'));
        expect(menu.lastShow['shouldSuggest'], isFalse);
      },
      variant: android,
    );

    testWidgets(
      'Back closes the menu and drops the selection; Android closing it '
      'otherwise keeps the selection',
      (tester) async {
        final menu = _AndroidMenu(tester);
        final controller = await pumpField(tester);

        await select(tester, controller, wordAt('today'));
        await menu.answer('onSystemHide', {'isBack': false});
        expect(find.byType(AndroidTextMenu), findsNothing);
        expect(controller.selection, wordAt('today'));

        await select(tester, controller, wordAt('today'));
        await menu.answer('onSystemHide', {'isBack': true});
        expect(find.byType(AndroidTextMenu), findsNothing);
        expect(
          controller.selection,
          TextSelection.collapsed(offset: _text.length),
        );
      },
      variant: android,
    );

    testWidgets("a password field's text never goes to Android", (
      tester,
    ) async {
      final menu = _AndroidMenu(tester);
      final controller = await pumpField(tester, isPassword: true);

      await select(tester, controller, wordAt('today'));

      expect(menu.lastShow.containsKey('context'), isFalse);
      expect(menu.kinds, isNot(contains('copy')));
    }, variant: android);
  });

  group('iOS', () {
    const iOS = TargetPlatformVariant({TargetPlatform.iOS});

    testWidgets("a text field shows Apple's own menu", (tester) async {
      final shown = <MethodCall>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'ContextMenu.showSystemContextMenu') {
            shown.add(call);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final controller = await pumpField(tester, hasAppleMenu: true);

      await select(tester, controller, wordAt('today'));

      expect(find.byType(SystemContextMenu), findsOneWidget);
      expect(shown, hasLength(1));
    }, variant: iOS);

    testWidgets('without Apple\'s menu, Flutter draws one', (tester) async {
      final controller = await pumpField(tester);

      await select(tester, controller, wordAt('today'));

      expect(find.byType(SystemContextMenu), findsNothing);
      expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
      expect(find.text('Copy'), findsOneWidget);
    }, variant: iOS);
  });
}
