import 'dart:convert';
import 'dart:math' as math;

import 'package:anchor/core/theme/legacy_material_bridge.dart';
import 'package:anchor/core/theme/tokens/anchor_tokens.dart';
import 'package:anchor/core/widgets/app_text_magnifier.dart';
import 'package:anchor/features/notes/presentation/editor/caret_handle_controller.dart';
import 'package:anchor/features/notes/presentation/editor/editor_link.dart';
import 'package:anchor/features/notes/presentation/editor/editor_palette.dart';
import 'package:anchor/features/notes/presentation/editor/list_markers.dart';
import 'package:anchor/features/notes/presentation/editor/rich_text_editor.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _words = 'The quick brown fox jumps';

String _note(List<(String, String?)> lines) => jsonEncode({
  'ops': [
    for (final (text, list) in lines) ...[
      if (text.isNotEmpty) {'insert': text},
      {
        'insert': '\n',
        if (list != null) 'attributes': {'list': list},
      },
    ],
  ],
});

final _twoLines = _note(const [(_words, null), ('over the lazy dog', null)]);

final _plain = AnchorColors.light.notes['none']!;

final _palette = EditorPalette(
  muted: _plain.muted,
  surface: _plain.surface,
  border: _plain.border,
  background: _plain.bg,
  highlightFill: (name) => AnchorColors.light.highlights[name]!.fill,
  highlightInk: (name) => AnchorColors.light.highlights[name]!.ink!,
);

Finder _painted(String painter) => find.byWidgetPredicate(
  (widget) =>
      widget is CustomPaint && '${widget.painter.runtimeType}' == painter,
);

/// Android's handle, under the caret or an end of the selection.
final _drop = _painted('_TextSelectionHandlePainter');

/// Apple's handle, over an end of the selection.
final _bar = _painted('_CupertinoTextSelectionHandlePainter');

final _magnifier = find.byType(AppTextMagnifier);

final _phones = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});

bool get _isApple => defaultTargetPlatform == TargetPlatform.iOS;

void main() {
  final haptics = <Object?>[];
  final menuCalls = <String>[];

  setUp(() {
    haptics.clear();
    menuCalls.clear();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') haptics.add(call.arguments);
      return null;
    });
    const menuChannel = MethodChannel('anchor/text_menu');
    messenger.setMockMethodCallHandler(menuChannel, (call) async {
      menuCalls.add(call.method);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(menuChannel, null);
    });
  });

  Future<RichTextEditorState> pumpEditor(
    WidgetTester tester, {
    String? content,
    bool canEdit = true,
    bool isCheckedFolded = false,
    Rect? visibleArea,
    ValueChanged<EditorLink>? onLinkTap,
  }) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    final key = GlobalKey<RichTextEditorState>();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates:
            FlutterQuillLocalizations.localizationsDelegates,
        theme: ThemeData(platform: defaultTargetPlatform),
        builder: (context, child) => LegacyMaterialBridge(child: child!),
        home: Scaffold(
          body: SingleChildScrollView(
            controller: scroll,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 80, 16, 400),
              child: RichTextEditor(
                key: key,
                initialContent: content ?? _twoLines,
                focusNode: focusNode,
                canEdit: canEdit,
                isCheckedFolded: isCheckedFolded,
                scrollController: scroll,
                palette: _palette,
                visibleArea: visibleArea == null ? null : () => visibleArea,
                onLinkTap: onLinkTap,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return key.currentState!;
  }

  RenderEditor editorOf(WidgetTester tester) =>
      tester.allRenderObjects.whereType<RenderEditor>().first;

  Offset charAt(WidgetTester tester, int offset) {
    final editor = editorOf(tester);
    return editor.localToGlobal(
      editor.getLocalRectForCaret(TextPosition(offset: offset)).center,
    );
  }

  Future<void> tapAt(WidgetTester tester, Offset place) async {
    await tester.tapAt(place);
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();
  }

  Future<TestGesture> grab(WidgetTester tester, Offset place) async {
    final gesture = await tester.startGesture(place);
    await gesture.moveBy(const Offset(5, 0));
    await tester.pump();
    return gesture;
  }

  Future<void> expectHidden(WidgetTester tester, {String? reason}) async {
    await tester.pumpAndSettle();
    expect(_drop, findsNothing, reason: reason);
  }

  testWidgets('a tap in the text shows the handle under the caret, with its '
      'tip at the caret', (tester) async {
    final state = await pumpEditor(tester);
    expect(_drop, findsNothing);

    await tapAt(tester, charAt(tester, 6));

    expect(state.selection, const TextSelection.collapsed(offset: 6));
    final drop = tester.getRect(_drop);
    final caret = state.caretRect()!;
    expect(drop.center.dx, moreOrLessEquals(caret.center.dx, epsilon: 0.6));
    expect(drop.top, moreOrLessEquals(caret.bottom, epsilon: 1));
    expect(_magnifier, findsNothing);
  });

  testWidgets('the handle fades once it is left alone', (tester) async {
    await pumpEditor(tester);
    await tapAt(tester, charAt(tester, 6));

    await tester.pump(CaretHandleController.idleTime ~/ 2);
    expect(_drop, findsOneWidget);
    await tester.pump(CaretHandleController.idleTime ~/ 2);
    await expectHidden(tester);
  });

  testWidgets('dragging it moves the caret by the character, with a tick for '
      'each and a magnifier', (tester) async {
    final state = await pumpEditor(tester);
    await tapAt(tester, charAt(tester, 6));

    final gesture = await grab(tester, tester.getCenter(_drop));
    expect(_magnifier, findsOneWidget);
    haptics.clear();
    final from = charAt(tester, state.selection.baseOffset);
    final start = state.selection.baseOffset;
    for (var offset = start + 1; offset <= 12; offset++) {
      await gesture.moveBy(
        Offset(charAt(tester, offset).dx - charAt(tester, offset - 1).dx, 0),
      );
      await tester.pump();
    }

    expect(charAt(tester, state.selection.baseOffset).dx, greaterThan(from.dx));
    expect(state.selection.baseOffset, closeTo(12, 1));
    expect(haptics, everyElement('HapticFeedbackType.selectionClick'));
    expect(haptics.length, state.selection.baseOffset - start);
    expect(
      tester.getCenter(_drop).dx,
      moreOrLessEquals(state.caretRect()!.center.dx, epsilon: 0.6),
    );

    await gesture.up();
    await tester.pumpAndSettle();
    expect(_magnifier, findsNothing);
    expect(_drop, findsOneWidget, reason: 'it can be dragged again');
    await tester.pump(CaretHandleController.idleTime);
    await expectHidden(tester);
  });

  testWidgets('it stays on its line until the finger is well past it', (
    tester,
  ) async {
    final state = await pumpEditor(tester);
    await tapAt(tester, charAt(tester, 6));
    final gesture = await grab(tester, tester.getCenter(_drop));
    final rowHeight = charAt(tester, 30).dy - charAt(tester, 6).dy;

    await gesture.moveBy(Offset(0, rowHeight / 2));
    await tester.pump();
    expect(state.selection.baseOffset, lessThan(_words.length));

    await gesture.moveBy(Offset(0, rowHeight / 2));
    await tester.pump();
    expect(state.selection.baseOffset, greaterThan(_words.length));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a drag may start beside the drop, and wins over scrolling', (
    tester,
  ) async {
    final state = await pumpEditor(
      tester,
      content: _note([for (var i = 0; i < 60; i++) ('line $i', null)]),
    );
    await tapAt(tester, charAt(tester, 4));
    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;

    final gesture = await tester.startGesture(
      tester.getCenter(_drop) + const Offset(16, 16),
    );
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(0, 5));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(scroll.offset, 0);
    expect(state.selection.baseOffset, greaterThan(8));
  });

  testWidgets('a tap in the words beside the drop moves the caret there', (
    tester,
  ) async {
    final state = await pumpEditor(tester);
    for (final offset in [6, 7, 5, 6]) {
      await tapAt(tester, charAt(tester, offset));
      expect(state.selection, TextSelection.collapsed(offset: offset));
      expect(_drop, findsOneWidget);
    }
  });

  testWidgets('a tap on the drop opens the text menu and closes it again', (
    tester,
  ) async {
    final state = await pumpEditor(tester);
    await tapAt(tester, charAt(tester, 6));

    await tapAt(tester, tester.getCenter(_drop));
    expect(menuCalls.last, 'show');
    expect(state.selection, const TextSelection.collapsed(offset: 6));

    await tapAt(tester, tester.getCenter(_drop));
    expect(menuCalls.last, 'hide');
    expect(state.selection, const TextSelection.collapsed(offset: 6));
  });

  testWidgets('a drag closes the text menu', (tester) async {
    await pumpEditor(tester);
    await tapAt(tester, charAt(tester, 6));
    await tapAt(tester, tester.getCenter(_drop));

    final gesture = await grab(tester, tester.getCenter(_drop));
    await tester.pump();
    expect(menuCalls.last, 'hide');
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('the next item can still be ticked beside the drop', (
    tester,
  ) async {
    final state = await pumpEditor(
      tester,
      content: _note(const [('milk', 'unchecked'), ('eggs', 'unchecked')]),
    );
    await tapAt(tester, charAt(tester, 0));
    final box = tester.getRect(
      find
          .descendant(
            of: find
                .byWidgetPredicate(
                  (w) => w is Semantics && w.properties.checked != null,
                )
                .at(1),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    expect(
      (tester.getCenter(_drop) - box.center).dx.abs(),
      lessThan(AnchorTokens.sizeTargetTouch / 2),
      reason: 'the box is under the area a drag can start in',
    );

    await tester.tapAt(box.center - const Offset(4, 0));
    await tester.pump();

    expect(state.checklistCount, (items: 2, checked: 1));
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });

  testWidgets('typing, selecting and losing focus hide it', (tester) async {
    final state = await pumpEditor(tester);

    await tapAt(tester, charAt(tester, 6));
    state.controller.replaceText(
      6,
      0,
      'x',
      const TextSelection.collapsed(offset: 7),
    );
    await expectHidden(tester, reason: 'typing');

    await tapAt(tester, charAt(tester, 6));
    expect(_drop, findsOneWidget);
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 9),
      ChangeSource.local,
    );
    await expectHidden(tester, reason: 'the keyboard moved the caret');

    await tapAt(tester, charAt(tester, 6));
    await tester.longPressAt(charAt(tester, 12));
    await tester.pumpAndSettle();
    expect(state.hasSelection, isTrue);
    expect(_drop, findsNWidgets(2), reason: "only the selection's handles");

    await tapAt(tester, charAt(tester, 6));
    expect(_drop, findsOneWidget);
    FocusManager.instance.primaryFocus!.unfocus();
    await expectHidden(tester, reason: 'no focus');
  });

  testWidgets("a double tap leaves only the selection's handles", (
    tester,
  ) async {
    final state = await pumpEditor(tester);
    await tester.tapAt(charAt(tester, 6));
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tapAt(charAt(tester, 6));
    await tester.pump(kDoubleTapTimeout);
    await tester.pumpAndSettle();

    expect(
      state.selection,
      const TextSelection(baseOffset: 4, extentOffset: 9),
    );
    expect(_drop, findsNWidgets(2));
  });

  testWidgets('an edit from elsewhere ends a drag', (tester) async {
    final state = await pumpEditor(tester);
    await tapAt(tester, charAt(tester, 6));
    final gesture = await grab(tester, tester.getCenter(_drop));

    state.controller.document.insert(0, 'New ');
    await tester.pumpAndSettle();
    expect(_drop, findsNothing);
    expect(_magnifier, findsNothing);
    final caret = state.selection;
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump();
    expect(state.selection, caret);
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('an empty note, a link and a note that is view-only show no '
      'handle', (tester) async {
    await pumpEditor(tester, content: _note(const [('', null)]));
    await tapAt(tester, charAt(tester, 0));
    expect(_drop, findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pumpEditor(tester, canEdit: false);
    await tapAt(tester, charAt(tester, 6));
    expect(_drop, findsNothing);

    await tester.pumpWidget(const SizedBox());
    final links = <EditorLink>[];
    await pumpEditor(
      tester,
      content: jsonEncode({
        'ops': [
          {'insert': 'Read '},
          {
            'insert': 'the guide',
            'attributes': {'link': 'https://example.com'},
          },
          {'insert': ' again\n'},
        ],
      }),
      onLinkTap: links.add,
    );
    await tapAt(tester, charAt(tester, 2));
    expect(_drop, findsOneWidget);
    await tapAt(tester, charAt(tester, 8));
    expect(links, hasLength(1));
    expect(_drop, findsNothing);
  });

  testWidgets('over folded items the caret stays above them, in the '
      "finger's column", (tester) async {
    final state = await pumpEditor(
      tester,
      isCheckedFolded: true,
      content: _note(const [
        ('Sharpen the shears', 'unchecked'),
        ('Order soil', 'checked'),
        ('Clean the pots', 'checked'),
        ('After the list', null),
      ]),
    );
    await tapAt(tester, charAt(tester, 6));
    final start = state.selection;
    final fold = tester.getRect(find.textContaining('2 checked items'));

    final gesture = await grab(tester, tester.getCenter(_drop));
    final caret = state.caretRect()!.center;
    await gesture.moveBy(Offset(0, fold.center.dy - caret.dy));
    await tester.pump();
    expect(state.selection.baseOffset, closeTo(start.baseOffset, 1));

    await gesture.moveBy(Offset(0, charAt(tester, 50).dy - fold.center.dy));
    await tester.pump();
    expect(
      state.controller.document.getPlainText(0, state.selection.baseOffset),
      contains('Aft'),
    );
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.textContaining('2 checked items'), findsOneWidget);
  });

  testWidgets('folding the checked items closes the text menu', (tester) async {
    await pumpEditor(
      tester,
      content: _note(const [
        ('Order soil', 'checked'),
        ('Clean the pots', 'checked'),
      ]),
    );
    await tapAt(tester, charAt(tester, 14));
    await tapAt(tester, tester.getCenter(_drop));
    expect(menuCalls.last, 'show');

    await tester.tap(find.textContaining('2 checked items'));
    await tester.pumpAndSettle();
    expect(menuCalls.last, 'hide');
  });

  for (final hasSelection in [false, true]) {
    testWidgets('folding the item with '
        '${hasSelection ? 'the selected word' : 'the caret'} leaves no handle, '
        'and a tap below the list unfolds it', (tester) async {
      final state = await pumpEditor(
        tester,
        content: _note(const [
          ('Order soil', 'checked'),
          ('Clean the pots', 'checked'),
        ]),
      );
      final handle = hasSelection && _isApple ? _bar : _drop;
      final end = 'Order soil\nClean the pots'.length;
      state.focusEnd();
      await tester.pump();
      if (hasSelection) {
        state.controller.updateSelection(
          TextSelection(baseOffset: end - 4, extentOffset: end),
          ChangeSource.local,
        );
      }
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      final hasHandle = hasSelection || !_isApple;
      expect(handle, hasHandle ? findsWidgets : findsNothing);

      await tester.tap(find.textContaining('2 checked items'));
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(find.byType(NoteCheckBox), findsNothing);
      expect(handle, findsNothing);

      state.focusEnd();
      await tester.pumpAndSettle(const Duration(milliseconds: 50));
      expect(find.byType(NoteCheckBox), findsNWidgets(2));
      expect(state.selection, TextSelection.collapsed(offset: end));
      expect(_drop, _isApple ? findsNothing : findsOneWidget);
    }, variant: _phones);
  }

  testWidgets('held past an edge it scrolls the note and takes the caret '
      'along', (tester) async {
    const area = Rect.fromLTRB(0, 60, 800, 400);
    final state = await pumpEditor(
      tester,
      content: _note([for (var i = 0; i < 60; i++) ('line $i', null)]),
      visibleArea: area,
    );
    await tapAt(tester, charAt(tester, 4));
    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;

    final gesture = await grab(tester, tester.getCenter(_drop));
    await gesture.moveTo(const Offset(60, 470));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(scroll.offset, greaterThan(100));
    final down = state.selection.baseOffset;
    expect(state.caretRect()!.bottom, lessThanOrEqualTo(area.bottom));

    await gesture.moveTo(const Offset(60, 20));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(scroll.offset, 0);
    expect(state.selection.baseOffset, lessThan(down));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('it hides while the caret is scrolled out of view', (
    tester,
  ) async {
    await pumpEditor(
      tester,
      content: _note([for (var i = 0; i < 60; i++) ('line $i', null)]),
      visibleArea: const Rect.fromLTRB(0, 60, 800, 400),
    );
    await tapAt(tester, charAt(tester, 4));
    final scroll = tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;

    scroll.jumpTo(200);
    await tester.pump();
    // The position is known once the scroll is laid out.
    scroll.jumpTo(201);
    await expectHidden(tester);

    scroll.jumpTo(0);
    await tester.pump();
    scroll.jumpTo(1);
    await tester.pumpAndSettle();
    expect(_drop, findsOneWidget);
  });

  testWidgets("there is none on iOS, whose text fields have none", (
    tester,
  ) async {
    await pumpEditor(tester);
    await tapAt(tester, charAt(tester, 6));
    expect(_drop, findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  group('a long press that moves the caret on iOS', () {
    const iOS = TargetPlatformVariant({TargetPlatform.iOS});

    Future<TestGesture> press(WidgetTester tester, Offset place) async {
      final gesture = await tester.startGesture(place);
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      await tester.pump();
      return gesture;
    }

    Future<RichTextEditorState> pumpEditing(
      WidgetTester tester, {
      String? content,
      Rect? visibleArea,
    }) async {
      final state = await pumpEditor(
        tester,
        content: content,
        visibleArea: visibleArea,
      );
      await tapAt(tester, charAt(tester, 2));
      return state;
    }

    testWidgets('shows the magnifier until the finger lifts, with no handle '
        'and no ticks', (tester) async {
      final state = await pumpEditing(tester);
      final gesture = await press(tester, charAt(tester, 6));
      expect(state.selection, const TextSelection.collapsed(offset: 6));
      expect(_magnifier, findsOneWidget);
      expect(_drop, findsNothing);

      await gesture.moveTo(charAt(tester, 12));
      await tester.pump();
      expect(state.selection, const TextSelection.collapsed(offset: 12));
      expect(_magnifier, findsOneWidget);
      expect(haptics, isEmpty);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(state.selection, const TextSelection.collapsed(offset: 12));
      expect(_magnifier, findsNothing);
    }, variant: iOS);

    testWidgets('keeps the caret under the finger from beside a short line', (
      tester,
    ) async {
      final state = await pumpEditing(
        tester,
        content: _note([('one two', null), ('three', null)]),
      );
      final gesture = await press(
        tester,
        charAt(tester, 7) + const Offset(200, 0),
      );
      expect(state.selection.baseOffset, 7);
      await gesture.moveTo(charAt(tester, 7) + const Offset(150, 0));
      await tester.pump();
      expect(state.selection.baseOffset, 7);
      await gesture.moveTo(charAt(tester, 3));
      await tester.pump();
      expect(state.selection.baseOffset, 3);
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: iOS);

    testWidgets('scrolls the note while held at an edge', (tester) async {
      final state = await pumpEditing(
        tester,
        content: _note([
          for (var i = 0; i < 80; i++) ('line $i of the note', null),
        ]),
        visibleArea: const Rect.fromLTRB(0, 60, 800, 400),
      );
      final gesture = await press(tester, charAt(tester, 6));
      await gesture.moveTo(const Offset(60, 430));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final scroll = tester
          .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
          .controller!;
      expect(scroll.offset, greaterThan(200));
      expect(state.selection.baseOffset, greaterThan(200));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_magnifier, findsNothing);
    }, variant: iOS);

    testWidgets('leaves no magnifier when iOS takes the touch away or the '
        'note loses the focus', (tester) async {
      final state = await pumpEditing(tester);
      var gesture = await press(tester, charAt(tester, 6));
      expect(_magnifier, findsOneWidget);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(_magnifier, findsNothing);

      gesture = await press(tester, charAt(tester, 9));
      expect(_magnifier, findsOneWidget);
      state.widget.focusNode.unfocus();
      await tester.pumpAndSettle();
      expect(_magnifier, findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: iOS);
  });

  group('the handles of a selection', () {
    Finder handles() => _isApple ? _bar : _drop;

    Future<void> select(
      WidgetTester tester,
      RichTextEditorState state,
      int start,
      int end,
    ) async {
      state.widget.focusNode.requestFocus();
      await tester.pump();
      state.controller.updateSelection(
        TextSelection(baseOffset: start, extentOffset: end),
        ChangeSource.local,
      );
      await tester.pumpAndSettle();
    }

    TextSelection range(int start, int end) =>
        TextSelection(baseOffset: start, extentOffset: end);

    ScrollController scrollOf(WidgetTester tester) => tester
        .widget<SingleChildScrollView>(find.byType(SingleChildScrollView))
        .controller!;

    String lines(int count) =>
        _note([for (var i = 0; i < count; i++) ('line $i of the note', null)]);

    testWidgets('stand at its two ends', (tester) async {
      final state = await pumpEditor(tester);
      await select(tester, state, 4, 9);

      expect(handles(), findsNWidgets(2));
      final start = tester.getRect(handles().first);
      final end = tester.getRect(handles().last);
      final from = charAt(tester, 4);
      final to = charAt(tester, 9);
      if (_isApple) {
        expect(start.center.dx, moreOrLessEquals(from.dx, epsilon: 1.5));
        expect(end.center.dx, moreOrLessEquals(to.dx, epsilon: 1.5));
        expect(start.top, lessThan(end.top));
      } else {
        expect(start.right, moreOrLessEquals(from.dx, epsilon: 1.5));
        expect(end.left, moreOrLessEquals(to.dx, epsilon: 1.5));
      }
      expect(_magnifier, findsNothing);
    }, variant: _phones);

    testWidgets('drag from anywhere around them, up and down too', (
      tester,
    ) async {
      final state = await pumpEditor(tester, content: lines(60));
      final scroll = scrollOf(tester);
      final second = 'line 0 of the note\n'.length;
      for (final isStart in [true, false]) {
        for (final beside in const [
          Offset.zero,
          Offset(20, 0),
          Offset(-20, 0),
          Offset(0, 20),
          Offset(0, -20),
          Offset(18, 18),
          Offset(-18, -18),
        ]) {
          await select(tester, state, second * 3 + 2, second * 5 + 4);
          final handle = isStart ? handles().first : handles().last;
          final gesture = await tester.startGesture(
            tester.getCenter(handle) + beside,
          );
          for (var i = 0; i < 12; i++) {
            await gesture.moveBy(Offset(0, isStart ? -4 : 4));
            await tester.pump();
          }
          final reason = '${isStart ? 'start' : 'end'} from $beside';
          expect(_magnifier, findsOneWidget, reason: reason);
          await gesture.up();
          await tester.pumpAndSettle();

          expect(_magnifier, findsNothing, reason: reason);
          expect(scroll.offset, 0, reason: reason);
          final selection = state.selection;
          if (isStart) {
            expect(selection.start, lessThan(second * 3), reason: reason);
            expect(selection.end, second * 5 + 4, reason: reason);
          } else {
            expect(selection.start, second * 3 + 2, reason: reason);
            expect(selection.end, greaterThan(second * 6), reason: reason);
          }
        }
      }
    }, variant: _phones);

    testWidgets('move by the character, with a tick for each on Android as in '
        'a text field', (tester) async {
      final state = await pumpEditor(tester);
      await select(tester, state, 4, 9);
      final gesture = await grab(tester, tester.getCenter(handles().last));
      final from = state.selection.end;
      haptics.clear();
      for (var offset = from + 1; offset <= 16; offset++) {
        await gesture.moveBy(
          Offset(charAt(tester, offset).dx - charAt(tester, offset - 1).dx, 0),
        );
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();

      expect(state.selection.start, 4);
      expect(state.selection.end, closeTo(16, 1));
      expect(haptics, hasLength(_isApple ? 0 : state.selection.end - from));
    }, variant: _phones);

    testWidgets('cross on iOS and keep a character on Android', (tester) async {
      final state = await pumpEditor(
        tester,
        content: _note(const [
          ('one two \u{1F468}\u{200D}\u{1F469} four', null),
        ]),
      );
      final emoji = 'one two '.length;
      final after = emoji + '\u{1F468}\u{200D}\u{1F469}'.length;
      await select(tester, state, emoji, after + 5);

      var gesture = await grab(tester, tester.getCenter(handles().last));
      await gesture.moveBy(
        Offset(charAt(tester, 1).dx - charAt(tester, after + 5).dx, 0),
      );
      await tester.pump();
      expect(state.selection, _isApple ? range(1, emoji) : range(emoji, after));
      expect(handles(), findsNWidgets(2));
      await gesture.up();
      await tester.pumpAndSettle();

      await select(tester, state, 0, after);
      gesture = await grab(tester, tester.getCenter(handles().first));
      await gesture.moveBy(
        Offset(charAt(tester, after + 4).dx - charAt(tester, 0).dx, 0),
      );
      await tester.pump();
      expect(state.selection.isCollapsed, isFalse);
      if (_isApple) {
        expect(state.selection.start, after);
      } else {
        expect(state.selection, range(emoji, after));
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: _phones);

    testWidgets('the nearest one moves when they are close together', (
      tester,
    ) async {
      final state = await pumpEditor(tester);
      for (final isStart in [true, false]) {
        await select(tester, state, 10, 11);
        final gesture = await tester.startGesture(
          tester.getCenter(isStart ? handles().first : handles().last),
        );
        final step = Offset(isStart ? -5 : 5, 0);
        for (var i = 0; i < 8; i++) {
          await gesture.moveBy(step);
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(
          isStart ? state.selection.end : state.selection.start,
          isStart ? 11 : 10,
        );
        expect(state.selection.end - state.selection.start, greaterThan(1));
      }
    }, variant: _phones);

    testWidgets('held still, a handle takes the drag and not a long press in '
        'the text', (tester) async {
      final state = await pumpEditor(tester);
      await select(tester, state, 4, 9);
      final gesture = await tester.startGesture(
        tester.getCenter(handles().last),
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(_magnifier, findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      expect(state.selection, range(4, 9));

      await gesture.moveBy(
        Offset(charAt(tester, 15).dx - charAt(tester, 9).dx, 0),
      );
      await tester.pump();
      expect(state.selection.start, 4);
      expect(state.selection.end, closeTo(15, 1));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_magnifier, findsNothing);
    }, variant: _phones);

    testWidgets('held at an edge they scroll the note, far from the other '
        'end', (tester) async {
      const area = Rect.fromLTRB(0, 60, 800, 400);
      final state = await pumpEditor(
        tester,
        content: lines(80),
        visibleArea: area,
      );
      await select(tester, state, 2, 10);
      final scroll = scrollOf(tester);

      final gesture = await grab(tester, tester.getCenter(handles().last));
      await gesture.moveTo(const Offset(60, 440));
      var last = 0.0;
      for (var i = 0; i < 90; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(scroll.offset, greaterThanOrEqualTo(last), reason: 'frame $i');
        last = scroll.offset;
      }
      expect(last, greaterThan(600));
      expect(state.selection.start, 2);
      expect(state.selection.end, greaterThan(400));
      expect(handles(), findsOneWidget, reason: 'the start is out of view');

      await gesture.up();
      await tester.pumpAndSettle();
      expect(scroll.offset, moreOrLessEquals(last, epsilon: 20));
    }, variant: _phones);

    testWidgets('scroll at the bottom of the screen too, where the finger '
        'cannot go past the edge', (tester) async {
      final state = await pumpEditor(
        tester,
        content: lines(80),
        canEdit: false,
      );
      await select(tester, state, 2, 10);
      final gesture = await grab(tester, tester.getCenter(handles().last));
      await gesture.moveTo(const Offset(60, 597));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(scrollOf(tester).offset, greaterThan(150));
      expect(state.selection.start, 2);
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: _phones);

    testWidgets('hide while their end is under a bar', (tester) async {
      final state = await pumpEditor(
        tester,
        content: lines(60),
        visibleArea: const Rect.fromLTRB(0, 60, 800, 400),
      );
      await select(tester, state, 2, 60);
      expect(handles(), findsNWidgets(2));

      final scroll = scrollOf(tester)..jumpTo(45);
      await tester.pumpAndSettle();
      expect(handles(), findsOneWidget);
      scroll.jumpTo(300);
      await tester.pumpAndSettle();
      expect(handles(), findsNothing);
      scroll.jumpTo(0);
      await tester.pumpAndSettle();
      expect(handles(), findsNWidgets(2));
    }, variant: _phones);

    testWidgets("Android's menu hides during a drag and comes back after it", (
      tester,
    ) async {
      final state = await pumpEditor(tester);
      await tester.longPressAt(charAt(tester, 6));
      await tester.pumpAndSettle();
      expect(state.selection, range(4, 9));
      expect(menuCalls.last, 'show');

      final gesture = await grab(tester, tester.getCenter(_drop.last));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump();
      expect(menuCalls.last, 'hide');
      expect(_drop, findsNWidgets(2));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(menuCalls.last, 'show');

      await tapAt(tester, tester.getCenter(_drop.last));
      expect(menuCalls.last, 'hide');
      await tapAt(tester, tester.getCenter(_drop.last));
      expect(menuCalls.last, 'show');
      expect(state.selection.start, 4);
    });

    testWidgets('a tap beside one goes to the text', (tester) async {
      final state = await pumpEditor(tester);
      await select(tester, state, 4, 9);
      final area = Rect.fromCenter(
        center: tester.getCenter(handles().last),
        width: AnchorTokens.sizeTargetTouch,
        height: AnchorTokens.sizeTargetTouch,
      );
      final beside = Offset(
        area.right - 8,
        math.max(area.top + 2, charAt(tester, 9).dy),
      );

      await tapAt(tester, beside);
      expect(state.selection.isCollapsed, isTrue);
      expect(state.selection.baseOffset, closeTo(10, 1));
      expect(_bar, findsNothing);
      expect(_drop, _isApple ? findsNothing : findsOneWidget);
    }, variant: _phones);

    testWidgets('an edit from elsewhere, a lost touch and a second finger '
        'end or leave the drag', (tester) async {
      final state = await pumpEditor(tester);
      await select(tester, state, 4, 9);
      var gesture = await grab(tester, tester.getCenter(handles().last));
      state.controller.updateSelection(range(10, 15), ChangeSource.local);
      await tester.pump();
      expect(_magnifier, findsNothing);
      await gesture.moveBy(const Offset(40, 0));
      await tester.pump();
      expect(state.selection, range(10, 15));
      await gesture.up();
      await tester.pumpAndSettle();

      gesture = await grab(tester, tester.getCenter(handles().last));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(_magnifier, findsNothing);

      gesture = await grab(tester, tester.getCenter(handles().last));
      final end = state.selection.end;
      final other = await tester.startGesture(
        tester.getCenter(handles().first),
        pointer: 7,
      );
      await other.moveBy(const Offset(-40, 0));
      await tester.pump();
      expect(state.selection, range(10, end));
      await other.up();
      await tester.pump();
      expect(_magnifier, findsOneWidget);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(_magnifier, findsNothing);
    }, variant: _phones);

    testWidgets('stay on the row they end at in a wrapped line', (
      tester,
    ) async {
      final state = await pumpEditor(
        tester,
        content: _note([(List.filled(40, 'word').join(' '), null)]),
      );
      final firstRow = charAt(tester, 0).dy;
      var wrap = 1;
      while (charAt(tester, wrap).dy == firstRow) {
        wrap++;
      }
      await select(tester, state, 2, wrap);
      final end = tester.getRect(handles().last);
      expect(end.center.dy, lessThan(firstRow + 40));

      final gesture = await grab(tester, tester.getCenter(handles().last));
      expect(state.selection, range(2, wrap));
      await gesture.moveBy(const Offset(-60, 0));
      await tester.pump();
      expect(state.selection.end, lessThan(wrap));
      expect(state.selection.end, greaterThan(wrap - 12));
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: _phones);

    testWidgets('go with the focus, and show in a view-only note', (
      tester,
    ) async {
      final state = await pumpEditor(tester);
      await select(tester, state, 4, 9);
      expect(handles(), findsNWidgets(2));
      FocusManager.instance.primaryFocus!.unfocus();
      await tester.pumpAndSettle();
      expect(handles(), findsNothing);

      await tester.pumpWidget(const SizedBox());
      final readOnly = await pumpEditor(tester, canEdit: false);
      await tester.longPressAt(charAt(tester, 6));
      await tester.pumpAndSettle();
      expect(readOnly.selection, range(4, 9));
      final gesture = await grab(tester, tester.getCenter(handles().last));
      await gesture.moveBy(const Offset(60, 0));
      await tester.pump();
      expect(readOnly.selection.end, greaterThan(9));
      await gesture.up();
      await tester.pumpAndSettle();
    }, variant: _phones);

    testWidgets("Apple's are as tall as their line", (tester) async {
      final state = await pumpEditor(
        tester,
        content: jsonEncode({
          'ops': [
            {'insert': 'Heading'},
            {
              'insert': '\n',
              'attributes': {'header': 1},
            },
            {'insert': 'and words\n'},
          ],
        }),
      );
      await select(tester, state, 2, 12);
      expect(
        tester.getSize(_bar.first).height,
        greaterThan(tester.getSize(_bar.last).height),
      );
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });
}
