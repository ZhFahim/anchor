import 'dart:convert';

import 'package:anchor/core/text_menu/android_text_menu.dart';
import 'package:anchor/core/text_menu/ios_text_menu.dart';
import 'package:anchor/core/theme/tokens/anchor_tokens.dart';
import 'package:anchor/features/notes/presentation/editor/editor_palette.dart';
import 'package:anchor/features/notes/presentation/editor/editor_text_menu.dart';
import 'package:anchor/features/notes/presentation/editor/rich_text_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _menuChannel = MethodChannel('anchor/text_menu');
const _clipboardChannel = MethodChannel('anchor/clipboard');
const _phoneNote = '{"ops":[{"insert":"Call +1 650 253 0000 today\\n"}]}';
const _boldNote =
    '{"ops":[{"insert":"bold","attributes":{"bold":true}},{"insert":" plain\\n"}]}';
const _codeNote =
    '{"ops":[{"insert":"let a"},{"insert":"\\n","attributes":{"code-block":true}}]}';

final _longNote = jsonEncode({
  'ops': [
    {
      'insert': [
        for (var line = 0; line < 60; line++)
          line == 10 ? 'the middle line\n' : 'line $line\n',
      ].join(),
    },
  ],
});

final _plain = AnchorColors.light.notes['none']!;

final _palette = EditorPalette(
  muted: _plain.muted,
  surface: _plain.surface,
  border: _plain.border,
  background: _plain.bg,
  highlightFill: (name) => AnchorColors.light.highlights[name]!.fill,
  highlightInk: (name) => AnchorColors.light.highlights[name]!.ink!,
);

/// What the app sends to the platform: Android's menu calls, and Apple's
/// menu through Flutter's own channel.
class _Platform {
  _Platform(this.tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_menuChannel, (call) async {
      androidCalls.add(call);
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'ContextMenu.showSystemContextMenu') {
        appleMenus.add(call.arguments as Map<Object?, Object?>);
      }
      return null;
    });
    messenger.setMockMethodCallHandler(
      _clipboardChannel,
      (call) async => clipboardChanges,
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(_menuChannel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(_clipboardChannel, null);
    });
  }

  final WidgetTester tester;
  final androidCalls = <MethodCall>[];
  final appleMenus = <Map<Object?, Object?>>[];

  /// The clipboard's change count on iOS.
  var clipboardChanges = 1;

  /// Apple's Copy or Cut: the clipboard changes, then iOS closes the menu.
  Future<void> copyInAppleMenu() async {
    clipboardChanges++;
    await closeAppleMenu(tester);
    await tester.pump();
  }

  Map<Object?, Object?> get lastShow =>
      androidCalls.lastWhere((call) => call.method == 'show').arguments
          as Map<Object?, Object?>;

  List<String> get androidKinds => [
    for (final item in lastShow['items']! as List<Object?>)
      (item! as Map<Object?, Object?>)['kind']! as String,
  ];

  List<String> get androidTitles => [
    for (final item in lastShow['items']! as List<Object?>)
      (item! as Map<Object?, Object?>)['title']! as String,
  ];

  List<String> get appleTypes => [
    for (final item in appleMenus.last['items']! as List<Object?>)
      (item! as Map<Object?, Object?>)['type']! as String,
  ];

  Future<void> answer(String method, Map<String, Object?> args) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      _menuChannel.name,
      _menuChannel.codec.encodeMethodCall(
        MethodCall(method, {'menuId': lastShow['menuId'], ...args}),
      ),
      (_) {},
    );
    await tester.pump();
  }
}

Future<RichTextEditorState> pumpEditor(
  WidgetTester tester, {
  String content = _phoneNote,
  bool canEdit = true,
  bool hasAppleMenu = false,
  Rect? Function()? visibleArea,
}) async {
  final focusNode = FocusNode();
  addTearDown(focusNode.dispose);
  final scroll = ScrollController();
  addTearDown(scroll.dispose);
  final key = GlobalKey<RichTextEditorState>();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: FlutterQuillLocalizations.localizationsDelegates,
      // iOS 16 and later report this.
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(supportsShowingSystemContextMenu: hasAppleMenu),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          controller: scroll,
          child: RichTextEditor(
            key: key,
            initialContent: content,
            focusNode: focusNode,
            canEdit: canEdit,
            scrollController: scroll,
            palette: _palette,
            visibleArea: visibleArea,
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  if (canEdit) {
    await tester.tapAt(
      tester.getTopLeft(find.byType(QuillRawEditor)) + const Offset(4, 8),
    );
  } else {
    focusNode.requestFocus();
  }
  await tester.pump(kDoubleTapTimeout);
  return key.currentState!;
}

QuillRawEditorState rawEditorOf(WidgetTester tester) =>
    tester.state<QuillRawEditorState>(find.byType(QuillRawEditor));

/// Selects as a gesture would and opens the menu.
Future<void> select(
  WidgetTester tester,
  RichTextEditorState state,
  TextSelection selection,
) async {
  state.controller.updateSelection(selection, ChangeSource.local);
  await tester.pump();
  rawEditorOf(tester).showToolbar();
  await tester.pump();
}

TextSelection wordIn(RichTextEditorState state, String word) {
  final start = state.getPlainText().indexOf(word);
  return TextSelection(baseOffset: start, extentOffset: start + word.length);
}

Object? opsOf(RichTextEditorState state) =>
    jsonDecode(state.getContent())['ops'];

/// iOS closing Apple's menu itself, as at a touch outside it.
Future<void> closeAppleMenu(WidgetTester tester) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    SystemChannels.platform.name,
    SystemChannels.platform.codec.encodeMethodCall(
      const MethodCall('ContextMenu.onDismissSystemContextMenu'),
    ),
    (_) {},
  );
  await tester.pump();
}

final _shownAppleMenu = find.byWidgetPredicate(
  (widget) => widget is IOSTextMenu && widget.items.isNotEmpty,
);

void main() {
  setUp(() {
    EditorTextMenu.resetForTesting();
    IOSTextMenu.resetForTesting();
  });

  group('Android', () {
    const android = TargetPlatformVariant({TargetPlatform.android});

    testWidgets(
      "the editor shows Android's own menu: other apps' actions with a "
      'selection, no Cut or Copy at a bare caret',
      (tester) async {
        final platform = _Platform(tester);
        EditorTextMenu.processTextActionsForTesting = const [
          ProcessTextAction('translate', 'Translate'),
        ];
        final state = await pumpEditor(tester);

        await select(tester, state, wordIn(state, 'today'));
        expect(find.byType(AndroidTextMenu), findsOneWidget);
        expect(
          platform.androidKinds,
          containsAllInOrder(['cut', 'copy', 'share', 'custom']),
        );
        expect(platform.androidTitles, contains('Translate'));
        expect(platform.lastShow['context'], startsWith('Call +1 650'));

        await select(tester, state, const TextSelection.collapsed(offset: 4));
        expect(platform.androidKinds, isNot(contains('cut')));
        expect(platform.androidKinds, isNot(contains('copy')));
        expect(platform.androidTitles, isNot(contains('Translate')));
      },
      variant: android,
    );

    testWidgets('Android widens a new word in a note to what it recognizes', (
      tester,
    ) async {
      final platform = _Platform(tester);
      final state = await pumpEditor(tester);

      await select(tester, state, wordIn(state, '650'));
      expect(platform.lastShow['shouldSuggest'], isTrue);

      final phone = wordIn(state, '+1 650 253 0000');
      await platform.answer('onSmartSelection', {
        'start': phone.start,
        'end': phone.end,
      });
      // Quill builds its menu again a frame after the selection moves.
      await tester.pump();

      expect(state.controller.selection, phone);
      expect(platform.lastShow['contextStart'], isNot(0));
      expect(platform.lastShow['shouldSuggest'], isFalse);
    }, variant: android);

    testWidgets('Back closes the menu and drops the selection in a note', (
      tester,
    ) async {
      final platform = _Platform(tester);
      final state = await pumpEditor(tester);
      final today = wordIn(state, 'today');

      await select(tester, state, today);
      await platform.answer('onSystemHide', {'isBack': true});

      expect(find.byType(AndroidTextMenu), findsNothing);
      expect(
        state.controller.selection,
        TextSelection.collapsed(offset: today.end),
      );
    }, variant: android);

    testWidgets('no menu while the selection is out of view', (tester) async {
      final platform = _Platform(tester);
      final state = await pumpEditor(
        tester,
        visibleArea: () => const Rect.fromLTWH(0, 2000, 400, 400),
      );

      await select(tester, state, wordIn(state, 'today'));

      expect(find.byType(AndroidTextMenu), findsNothing);
      expect(
        platform.androidCalls.where((call) => call.method == 'show'),
        [isEmpty].first,
      );
    }, variant: android);
  });

  group('iOS', () {
    const iOS = TargetPlatformVariant({TargetPlatform.iOS});

    testWidgets(
      "the editor shows Apple's own items: Select All and Scan Text only at "
      'a bare caret',
      (tester) async {
        final platform = _Platform(tester);
        final state = await pumpEditor(tester, hasAppleMenu: true);
        EditorTextMenu.isLiveTextAvailableForTesting = true;

        await select(tester, state, wordIn(state, 'today'));
        expect(find.byType(IOSTextMenu), findsOneWidget);
        expect(platform.appleTypes, [
          'cut',
          'copy',
          'paste',
          'lookUp',
          'searchWeb',
          'share',
        ]);

        await select(tester, state, const TextSelection.collapsed(offset: 4));
        expect(platform.appleTypes, [
          'paste',
          'selectAll',
          'captureTextFromCamera',
        ]);
      },
      variant: iOS,
    );

    testWidgets(
      "a note you can only view gets Flutter's drawing with Apple's items",
      (tester) async {
        final platform = _Platform(tester);
        final state = await pumpEditor(
          tester,
          canEdit: false,
          hasAppleMenu: true,
        );

        await select(tester, state, wordIn(state, 'today'));

        expect(platform.appleMenus, isEmpty);
        expect(find.byType(AdaptiveTextSelectionToolbar), findsOneWidget);
        for (final label in ['Copy', 'Look Up', 'Search Web']) {
          expect(find.text(label), findsOneWidget, reason: label);
        }
        expect(find.textContaining('Share'), findsOneWidget);
        expect(find.text('Select All'), findsNothing);
        expect(find.text('Cut'), findsNothing);
      },
      variant: iOS,
    );

    /// Opens Apple's menu at the end of "plain" and pastes "bold" with it,
    /// which arrives as typed text while the menu is open.
    Future<void> pasteBoldAfterPlain(
      WidgetTester tester,
      RichTextEditorState state,
    ) async {
      await select(tester, state, const TextSelection.collapsed(offset: 10));
      await tester.pump();
      expect(IOSTextMenu.isVisible, isTrue);
      state.controller.replaceText(
        10,
        0,
        'bold',
        const TextSelection.collapsed(offset: 14),
      );
      await tester.pump();
    }

    const pastedBold = [
      {
        'insert': 'bold',
        'attributes': {'bold': true},
      },
      {'insert': ' plain'},
      {
        'insert': 'bold',
        'attributes': {'bold': true},
      },
      {'insert': '\n'},
    ];
    const pastedPlain = [
      {
        'insert': 'bold',
        'attributes': {'bold': true},
      },
      {'insert': ' plainbold\n'},
    ];

    testWidgets(
      "Apple's Paste of words copied from a note keeps their formatting",
      (tester) async {
        final platform = _Platform(tester);
        final state = await pumpEditor(
          tester,
          content: _boldNote,
          hasAppleMenu: true,
        );
        await select(tester, state, wordIn(state, 'bold'));
        await platform.copyInAppleMenu();

        await pasteBoldAfterPlain(tester, state);

        expect(opsOf(state), pastedBold);
      },
      variant: iOS,
    );

    testWidgets("Apple's Paste of an address copied from a note links it", (
      tester,
    ) async {
      const address = 'https://example.com';
      final platform = _Platform(tester);
      final state = await pumpEditor(
        tester,
        content: jsonEncode({
          'ops': [
            {'insert': '$address and '},
            {
              'insert': 'old.example.com',
              'attributes': {'link': 'https://old.example.com'},
            },
            {'insert': '\n'},
          ],
        }),
        hasAppleMenu: true,
      );
      await select(tester, state, wordIn(state, address));
      await platform.copyInAppleMenu();

      final old = wordIn(state, 'old.example.com');
      await select(tester, state, old);
      await tester.pump();
      expect(IOSTextMenu.isVisible, isTrue);
      state.controller.replaceText(
        old.start,
        old.end - old.start,
        address,
        TextSelection.collapsed(offset: old.start + address.length),
      );
      await tester.pump();

      expect(opsOf(state), [
        {'insert': '$address and '},
        {
          'insert': address,
          'attributes': {'link': address},
        },
        {'insert': '\n'},
      ]);
    }, variant: iOS);

    testWidgets('words only selected, not copied, paste plain', (tester) async {
      _Platform(tester);
      final state = await pumpEditor(
        tester,
        content: _boldNote,
        hasAppleMenu: true,
      );
      await select(tester, state, wordIn(state, 'bold'));
      await closeAppleMenu(tester);

      await pasteBoldAfterPlain(tester, state);

      expect(opsOf(state), pastedPlain);
    }, variant: iOS);

    testWidgets('the same words copied again elsewhere paste plain', (
      tester,
    ) async {
      final platform = _Platform(tester);
      final state = await pumpEditor(
        tester,
        content: _boldNote,
        hasAppleMenu: true,
      );
      await select(tester, state, wordIn(state, 'bold'));
      await platform.copyInAppleMenu();
      platform.clipboardChanges++;

      await pasteBoldAfterPlain(tester, state);

      expect(opsOf(state), pastedPlain);
    }, variant: iOS);

    testWidgets("Apple's menu comes back after a selection handle is dragged", (
      tester,
    ) async {
      final platform = _Platform(tester);
      final state = await pumpEditor(
        tester,
        content: _longNote,
        hasAppleMenu: true,
      );
      await select(tester, state, wordIn(state, 'middle'));
      final renderEditor = rawEditorOf(tester).renderEditor;
      final end = renderEditor.localToGlobal(
        renderEditor
            .getEndpointsForSelection(state.controller.selection)
            .last
            .point,
      );

      final gesture = await tester.startGesture(end + const Offset(0, 4));
      await closeAppleMenu(tester);
      expect(_shownAppleMenu, findsNothing);
      for (var step = 0; step < 4; step++) {
        await gesture.moveBy(const Offset(15, 0));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();

      final selection = state.controller.selection;
      expect(selection.start, wordIn(state, 'middle').start);
      expect(selection.end, greaterThan(wordIn(state, 'middle').end));
      expect(_shownAppleMenu, findsOneWidget);
      expect(platform.appleMenus, hasLength(2));
    }, variant: iOS);

    testWidgets('a touch that does not scroll, such as on the formatting bar, '
        'leaves the menu closed', (tester) async {
      var selection = const TextSelection(baseOffset: 2, extentOffset: 6);
      var opened = 0;
      final reopener = EditorMenuReopener(
        isScrolling: () => null,
        selection: () => selection,
        open: () => opened++,
      );
      addTearDown(reopener.dispose);

      Future<void> touch(TextSelection after) async {
        final gesture = await tester.startGesture(const Offset(10, 10));
        reopener.closedByIos();
        selection = after;
        await gesture.up();
      }

      await touch(selection);
      expect(opened, 0);
      await touch(const TextSelection.collapsed(offset: 3));
      expect(opened, 0);
      await touch(const TextSelection(baseOffset: 3, extentOffset: 9));
      expect(opened, 0);
    }, variant: iOS);

    testWidgets(
      "Apple's menu comes back after a scroll that starts with the touch "
      'that closed it',
      (tester) async {
        final platform = _Platform(tester);
        final state = await pumpEditor(
          tester,
          content: _longNote,
          hasAppleMenu: true,
        );
        await select(tester, state, wordIn(state, 'middle'));
        expect(platform.appleMenus, hasLength(1));

        final gesture = await tester.startGesture(
          tester.getTopLeft(find.byType(QuillRawEditor)) +
              const Offset(100, 450),
        );
        await closeAppleMenu(tester);
        expect(_shownAppleMenu, findsNothing);

        for (var step = 0; step < 4; step++) {
          await gesture.moveBy(const Offset(0, -20));
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();

        expect(_shownAppleMenu, findsOneWidget);
        expect(platform.appleMenus, hasLength(2));
        expect(state.controller.selection, wordIn(state, 'middle'));
      },
      variant: iOS,
    );

    testWidgets(
      'closed with no touch on the note, as by the keyboard, it stays closed '
      'after a later scroll',
      (tester) async {
        final platform = _Platform(tester);
        final state = await pumpEditor(
          tester,
          content: _longNote,
          hasAppleMenu: true,
        );
        await select(tester, state, wordIn(state, 'middle'));
        await closeAppleMenu(tester);

        await tester.dragFrom(
          tester.getTopLeft(find.byType(QuillRawEditor)) +
              const Offset(100, 450),
          const Offset(0, -80),
        );
        await tester.pumpAndSettle();

        expect(_shownAppleMenu, findsNothing);
        expect(platform.appleMenus, hasLength(1));
      },
      variant: iOS,
    );

    testWidgets('the same words typed with no menu open stay plain', (
      tester,
    ) async {
      _Platform(tester);
      final state = await pumpEditor(
        tester,
        content: _boldNote,
        hasAppleMenu: true,
      );
      await select(tester, state, wordIn(state, 'bold'));
      rawEditorOf(tester).hideToolbar();
      await tester.pump();
      expect(IOSTextMenu.isVisible, isFalse);

      state.controller.replaceText(
        10,
        0,
        'bold',
        const TextSelection.collapsed(offset: 14),
      );
      await tester.pump();

      expect(opsOf(state), [
        {
          'insert': 'bold',
          'attributes': {'bold': true},
        },
        {'insert': ' plainbold\n'},
      ]);
    }, variant: iOS);
  });

  group('text put in as if typed', () {
    testWidgets('lines go on as open items after a checked one', (
      tester,
    ) async {
      _Platform(tester);
      final state = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"done"},'
            '{"insert":"\\n","attributes":{"list":"checked"}}]}',
      );

      state.controller.replaceText(
        4,
        0,
        '\none\ntwo',
        const TextSelection.collapsed(offset: 12),
      );
      await tester.pump();

      expect(opsOf(state), [
        {'insert': 'done'},
        {
          'insert': '\n',
          'attributes': {'list': 'checked'},
        },
        for (final word in ['one', 'two']) ...[
          {'insert': word},
          {
            'insert': '\n',
            'attributes': {'list': 'unchecked'},
          },
        ],
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 12),
      );
    });

    testWidgets('a line copied in a note keeps its kind', (tester) async {
      _Platform(tester);
      final state = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"milk and tea"},'
            '{"insert":"\\n","attributes":{"list":"bullet"}},'
            '{"insert":"\\n","attributes":{"list":"unchecked"}}]}',
      );
      state.controller
        ..updateSelection(
          const TextSelection(baseOffset: 0, extentOffset: 13),
          ChangeSource.local,
        )
        ..clipboardSelection(true)
        ..updateSelection(
          const TextSelection.collapsed(offset: 13),
          ChangeSource.local,
        );

      state.controller.replaceText(
        13,
        0,
        'milk and tea\n',
        const TextSelection.collapsed(offset: 26),
      );
      await tester.pump();

      expect(opsOf(state), [
        for (var line = 0; line < 2; line++) ...[
          {'insert': 'milk and tea'},
          {
            'insert': '\n',
            'attributes': {'list': 'bullet'},
          },
        ],
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 25),
      );
    });

    testWidgets('a copied word that is typed again stays plain', (
      tester,
    ) async {
      _Platform(tester);
      final state = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"milk","attributes":{"bold":true}},'
            '{"insert":" and \\n"}]}',
      );
      state.controller
        ..updateSelection(
          const TextSelection(baseOffset: 0, extentOffset: 4),
          ChangeSource.local,
        )
        ..clipboardSelection(true)
        ..updateSelection(
          const TextSelection.collapsed(offset: 9),
          ChangeSource.local,
        );

      state.controller.replaceText(
        9,
        0,
        'milk',
        const TextSelection.collapsed(offset: 13),
      );
      await tester.pump();

      expect(opsOf(state), [
        {
          'insert': 'milk',
          'attributes': {'bold': true},
        },
        {'insert': ' and milk\n'},
      ]);
    });

    testWidgets(
      'lines over a selected checked item leave open items after the first',
      (tester) async {
        _Platform(tester);
        final state = await pumpEditor(
          tester,
          content:
              '{"ops":[{"insert":"done"},'
              '{"insert":"\\n","attributes":{"list":"checked"}}]}',
        );
        state.controller.updateSelection(
          const TextSelection(baseOffset: 0, extentOffset: 4),
          ChangeSource.local,
        );

        state.controller.replaceText(
          0,
          4,
          'one\ntwo',
          const TextSelection.collapsed(offset: 7),
        );
        await tester.pump();

        expect(opsOf(state), [
          for (final (word, list) in [
            ('one', 'checked'),
            ('two', 'unchecked'),
          ]) ...[
            {'insert': word},
            {
              'insert': '\n',
              'attributes': {'list': list},
            },
          ],
        ]);
      },
    );
  });

  group('an address put in as if typed', () {
    testWidgets('goes in as a link at the caret', (tester) async {
      _Platform(tester);
      final state = await pumpEditor(tester, content: _boldNote);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 10),
        ChangeSource.local,
      );

      state.controller.replaceText(
        10,
        0,
        ' https://example.com ',
        const TextSelection.collapsed(offset: 31),
      );
      await tester.pump();

      expect(opsOf(state), [
        {
          'insert': 'bold',
          'attributes': {'bold': true},
        },
        {'insert': ' plain'},
        {
          'insert': 'https://example.com',
          'attributes': {'link': 'https://example.com'},
        },
        {'insert': '\n'},
      ]);
    });

    testWidgets(
      'over selected words links them, even when Quill leaves out the start '
      'they share',
      (tester) async {
        _Platform(tester);
        final state = await pumpEditor(
          tester,
          content: '{"ops":[{"insert":"hello there\\n"}]}',
        );
        state.controller.updateSelection(
          const TextSelection(baseOffset: 0, extentOffset: 5),
          ChangeSource.local,
        );

        // "hello" and "https://example.com" share the "h".
        state.controller.replaceText(
          1,
          4,
          'ttps://example.com',
          const TextSelection.collapsed(offset: 19),
        );
        await tester.pump();

        expect(opsOf(state), [
          {
            'insert': 'hello',
            'attributes': {'link': 'https://example.com'},
          },
          {'insert': ' there\n'},
        ]);
        expect(
          state.controller.selection,
          const TextSelection.collapsed(offset: 5),
        );
      },
    );

    testWidgets('stays as it is in code', (tester) async {
      _Platform(tester);
      final state = await pumpEditor(tester, content: _codeNote);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        ChangeSource.local,
      );

      state.controller.replaceText(
        5,
        0,
        'https://example.com',
        const TextSelection.collapsed(offset: 24),
      );
      await tester.pump();

      expect(state.getPlainText(), 'let ahttps://example.com');
      expect(jsonEncode(opsOf(state)), isNot(contains('"link"')));
    });

    testWidgets('other words stay as they are', (tester) async {
      _Platform(tester);
      final state = await pumpEditor(tester, content: _boldNote);

      state.controller.replaceText(
        10,
        0,
        ' and more',
        const TextSelection.collapsed(offset: 19),
      );
      await tester.pump();

      expect(state.getPlainText(), 'bold plain and more');
      expect(jsonEncode(opsOf(state)), isNot(contains('"link"')));
    });
  });
}
