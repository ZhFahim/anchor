import 'dart:convert';

import 'package:anchor/core/theme/legacy_material_bridge.dart';
import 'package:anchor/core/theme/tokens/anchor_tokens.dart';
import 'package:anchor/features/notes/presentation/editor/document_lines.dart';
import 'package:anchor/features/notes/presentation/editor/editor_format.dart';
import 'package:anchor/features/notes/presentation/editor/editor_link.dart';
import 'package:anchor/features/notes/presentation/editor/editor_palette.dart';
import 'package:anchor/features/notes/presentation/editor/editor_text_menu.dart';
import 'package:anchor/features/notes/presentation/editor/line_kind.dart';
import 'package:anchor/features/notes/presentation/editor/rich_text_editor.dart';
import 'package:anchor/features/notes/presentation/editor/slash_hint.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
// ignore: experimental_member_use
import 'package:flutter_quill/internal.dart';
// ignore: implementation_imports
import 'package:flutter_quill/src/editor/widgets/text/text_line.dart'
    show RenderEditableTextLine;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _shortNote = '{"ops":[{"insert":"hi\\n"}]}';
const _boldNote =
    '{"ops":[{"insert":"bold","attributes":{"bold":true}},{"insert":" plain\\n"}]}';
const _linkNote =
    '{"ops":[{"insert":"site","attributes":{"link":"https://example.com"}},{"insert":" end\\n"}]}';

final _plain = AnchorColors.light.notes['none']!;

final palette = EditorPalette(
  muted: _plain.muted,
  surface: _plain.surface,
  border: _plain.border,
  background: _plain.bg,
  highlightFill: (name) => AnchorColors.light.highlights[name]!.fill,
  highlightInk: (name) => AnchorColors.light.highlights[name]!.ink!,
);

Widget wrap(Widget Function(ScrollController scroll) builder) {
  return MaterialApp(
    // Quill reads Flutter's own theme, which the app gives it through the
    // bridge. Without both, the fallback theme keeps the first test's
    // platform.
    theme: ThemeData(platform: defaultTargetPlatform),
    builder: (context, child) => LegacyMaterialBridge(child: child!),
    localizationsDelegates: FlutterQuillLocalizations.localizationsDelegates,
    home: Scaffold(body: _Scroller(builder: builder)),
  );
}

class _Scroller extends StatefulWidget {
  const _Scroller({required this.builder});

  final Widget Function(ScrollController scroll) builder;

  @override
  State<_Scroller> createState() => _ScrollerState();
}

class _ScrollerState extends State<_Scroller> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _scroll,
    child: widget.builder(_scroll),
  );
}

bool showsCaret(WidgetTester tester) => tester.allRenderObjects
    .whereType<RenderEditableTextLine>()
    .first
    .cursorCont
    .blink
    .value;

Finder checkboxSlot(int index) => find
    .byWidgetPredicate((w) => w is Semantics && w.properties.checked != null)
    .at(index);

// ignore: experimental_member_use
class _OtherAppClipboard extends ClipboardService {
  _OtherAppClipboard(this.html) : isReadable = true;

  _OtherAppClipboard.unreadable() : html = null, isReadable = false;

  final String? html;
  final bool isReadable;

  @override
  Future<String?> getHtmlText() async =>
      isReadable ? html : throw PlatformException(code: 'HTML_TEXT_NULL');

  @override
  Future<String?> getHtmlFile() async => null;

  @override
  Future<String?> getMarkdownFile() async => null;

  @override
  Future<Uint8List?> getImageFile() async => null;

  @override
  Future<Uint8List?> getGifFile() async => null;

  @override
  Future<void> copyImage(Uint8List imageBytes) async {}
}

void main() {
  Future<(RichTextEditorState, FocusNode)> pumpEditor(
    WidgetTester tester, {
    String content = _shortNote,
    bool canEdit = true,
    bool sortChecklistItems = true,
    VoidCallback? onChanged,
    ValueChanged<bool>? onEditingChanged,
    ValueChanged<EditorLink>? onLinkTap,
    VoidCallback? onReadOnlyTap,
    bool hasSlashHint = false,
    ValueChanged<bool>? onBlankChanged,
    ValueChanged<String>? onBackspaceAtStart,
    bool isCheckedFolded = false,
    ValueChanged<bool>? onCheckedFoldChanged,
  }) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      wrap(
        (scroll) => RichTextEditor(
          initialContent: content,
          focusNode: focusNode,
          canEdit: canEdit,
          sortChecklistItems: sortChecklistItems,
          onChanged: onChanged,
          onEditingChanged: onEditingChanged,
          onLinkTap: onLinkTap,
          onReadOnlyTap: onReadOnlyTap,
          hasSlashHint: hasSlashHint,
          onBlankChanged: onBlankChanged,
          onBackspaceAtStart: onBackspaceAtStart,
          isCheckedFolded: isCheckedFolded,
          onCheckedFoldChanged: onCheckedFoldChanged,
          scrollController: scroll,
          palette: palette,
        ),
      ),
    );
    await tester.pump();
    final state = tester.state<RichTextEditorState>(
      find.byType(RichTextEditor),
    );
    return (state, focusNode);
  }

  testWidgets('focusEnd focuses and moves the caret to the end', (
    tester,
  ) async {
    final (state, focusNode) = await pumpEditor(tester);
    expect(focusNode.hasFocus, isFalse);

    state.focusEnd();
    await tester.pump();

    expect(focusNode.hasFocus, isTrue);
    expect(showsCaret(tester), isTrue);
    expect(
      state.controller.selection,
      TextSelection.collapsed(offset: state.controller.document.length - 1),
    );
  });

  testWidgets('the caret blinks when a tap brings focus back from the title '
      'to where it was', (tester) async {
    final focusNode = FocusNode();
    final titleFocus = FocusNode();
    addTearDown(focusNode.dispose);
    addTearDown(titleFocus.dispose);
    await tester.pumpWidget(
      wrap(
        (scroll) => Column(
          children: [
            TextField(focusNode: titleFocus),
            RichTextEditor(
              initialContent: _shortNote,
              focusNode: focusNode,
              scrollController: scroll,
              palette: palette,
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    final state = tester.state<RichTextEditorState>(
      find.byType(RichTextEditor),
    );
    Offset pastTheEnd() {
      final editor = tester.allRenderObjects.whereType<RenderEditor>().first;
      final end = editor.getLocalRectForCaret(const TextPosition(offset: 2));
      return editor.localToGlobal(end.centerRight) + const Offset(40, 0);
    }

    await tester.tapAt(pastTheEnd());
    await tester.pumpAndSettle();
    titleFocus.requestFocus();
    await tester.pumpAndSettle();
    expect(titleFocus.hasFocus, isTrue);
    await tester.tapAt(pastTheEnd());
    await tester.pump(const Duration(milliseconds: 400));

    expect(focusNode.hasFocus, isTrue);
    expect(state.selection.baseOffset, 2);
    expect(showsCaret(tester), isTrue);
  });

  testWidgets('a read-only editor never counts as editing', (tester) async {
    final editing = <bool>[];
    final (_, focusNode) = await pumpEditor(
      tester,
      canEdit: false,
      onEditingChanged: editing.add,
    );

    focusNode.requestFocus();
    await tester.pump();

    expect(editing, isEmpty);
    expect(showsCaret(tester), isFalse);
  });

  testWidgets('a note that becomes editable takes the keyboard on a tap', (
    tester,
  ) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    Widget editor({required bool canEdit}) => wrap(
      (scroll) => RichTextEditor(
        initialContent: _shortNote,
        focusNode: focusNode,
        canEdit: canEdit,
        scrollController: scroll,
        palette: palette,
      ),
    );
    await tester.pumpWidget(editor(canEdit: false));
    await tester.pump();
    await tester.pumpWidget(editor(canEdit: true));
    await tester.pump();

    await tester.tap(find.text('hi', findRichText: true));
    await tester.pump(const Duration(seconds: 1));
    expect(tester.testTextInput.isVisible, isTrue);

    focusNode.unfocus();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.testTextInput.hasAnyClients, isFalse);
  });

  testWidgets('a screen reader reads a checkbox apart from the text', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpEditor(
      tester,
      content:
          '{"ops":[{"insert":"Milk"},'
          '{"insert":"\\n","attributes":{"list":"unchecked"}},'
          '{"insert":"Call the bank\\n"}]}',
    );

    expect(
      tester.getSemantics(checkboxSlot(0)),
      isSemantics(label: 'Milk', hasCheckedState: true, isChecked: false),
    );
    semantics.dispose();
  });

  testWidgets('a tap on a read-only note is reported', (tester) async {
    var taps = 0;
    await pumpEditor(tester, canEdit: false, onReadOnlyTap: () => taps++);

    await tester.tap(find.text('hi', findRichText: true));
    await tester.pump(const Duration(seconds: 1));

    expect(taps, 1);
  });

  testWidgets('onEditingChanged follows focus', (tester) async {
    final editing = <bool>[];
    final (state, focusNode) = await pumpEditor(
      tester,
      onEditingChanged: editing.add,
    );

    state.focusEnd();
    await tester.pump();
    focusNode.unfocus();
    await tester.pump();

    expect(editing, [true, false]);
    expect(showsCaret(tester), isFalse);
  });

  testWidgets('onChanged fires on document changes, not selection changes', (
    tester,
  ) async {
    var changes = 0;
    final (state, _) = await pumpEditor(tester, onChanged: () => changes++);

    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 1),
      ChangeSource.local,
    );
    await tester.pump();
    expect(changes, 0);

    state.controller.replaceText(0, 0, 'x', null);
    await tester.pump();
    expect(changes, 1);
  });

  testWidgets('typing does not rebuild the editor subtree', (tester) async {
    final (state, _) = await pumpEditor(tester);
    state.focusEnd();
    await tester.pump();

    final before = tester.widget(find.byType(QuillEditor));
    state.controller.replaceText(0, 0, 'x', null);
    await tester.pump();
    final after = tester.widget(find.byType(QuillEditor));

    expect(identical(before, after), isTrue);
  });

  testWidgets('typing in one item leaves the other items\' boxes as they were', (
    tester,
  ) async {
    const checklist =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"checked"}}]}';
    final (state, _) = await pumpEditor(tester, content: checklist);
    state.focusEnd();
    await tester.pump();
    final second = tester.widget(checkboxSlot(1));

    state.controller.replaceText(1, 0, 'x', null);
    await tester.pump();

    expect(identical(tester.widget(checkboxSlot(1)), second), isTrue);
    expect(tester.widget<Semantics>(checkboxSlot(0)).properties.label, 'ax');
    expect(tester.widget<Semantics>(checkboxSlot(1)).properties.checked, true);
  });

  testWidgets('list lines keep their spacing while typing', (tester) async {
    const checklist =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"c"},{"insert":"\\n","attributes":{"list":"checked"}}]}';
    final (state, _) = await pumpEditor(tester, content: checklist);
    state.focusEnd();
    await tester.pump();
    final boxes = [for (var i = 0; i < 3; i++) tester.getRect(checkboxSlot(i))];

    state.controller.replaceText(1, 0, 'x', null);
    await tester.pump();

    expect([
      for (var i = 0; i < 3; i++) tester.getRect(checkboxSlot(i)),
    ], boxes);
  });

  testWidgets('typing above a list leaves its lines laid out', (tester) async {
    const note =
        '{"ops":[{"insert":"x\\n"},'
        '{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"c"},{"insert":"\\n","attributes":{"list":"checked"}}]}';
    final (state, _) = await pumpEditor(tester, content: note);
    state.focusEnd();
    await tester.pump();
    RenderEditableTextLine lineOf(String words) {
      RenderObject? box = tester.renderObject(
        find.text(words, findRichText: true),
      );
      while (box is! RenderEditableTextLine) {
        box = box!.parent;
      }
      return box;
    }

    state.controller.replaceText(1, 0, 'y', null);
    await tester.pump(null, EnginePhase.build);

    expect(lineOf('a').debugNeedsLayout, isFalse);
    expect(lineOf('b').debugNeedsLayout, isFalse);
    await tester.pump();
  });

  testWidgets('list numbers follow a line that stops being numbered', (
    tester,
  ) async {
    const numbered =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"ordered"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"ordered"}},'
        '{"insert":"c"},{"insert":"\\n","attributes":{"list":"ordered"}}]}';
    final (state, _) = await pumpEditor(tester, content: numbered);
    expect(find.text('3.'), findsOneWidget);

    state.controller.formatText(1, 0, Attribute.clone(Attribute.ol, null));
    await tester.pump();

    expect(find.text('1.'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
    expect(find.text('3.'), findsNothing);
  });

  Map<String, dynamic> line(String text, [String? list, int? indent]) => {
    'insert': '$text\n',
    'attributes': ?(list == null ? null : {'list': list, 'indent': ?indent}),
  };

  testWidgets('a numbered list counts on after a sub-item of another kind, '
      'and from 1 again after plain text', (tester) async {
    await pumpEditor(
      tester,
      content: jsonEncode({
        'ops': [
          line('Step A', 'ordered'),
          line('a bullet', 'bullet', 1),
          line('Step B', 'ordered'),
          line('a task', 'unchecked', 1),
          line('Step C', 'ordered'),
          line('first part', 'ordered', 1),
          line('second part', 'ordered', 1),
          line('Step D', 'ordered'),
          line('only part', 'ordered', 1),
          line('plain words'),
          line('New list', 'ordered'),
        ],
      }),
    );

    for (final (marker, count) in [
      ('1.', 2),
      ('2.', 1),
      ('3.', 1),
      ('4.', 1),
      ('a.', 2),
      ('b.', 1),
    ]) {
      expect(find.text(marker), findsNWidgets(count), reason: marker);
    }
  });

  testWidgets('numbered sub-items start over under every item', (tester) async {
    await pumpEditor(
      tester,
      content: jsonEncode({
        'ops': [
          line('Monday', 'bullet'),
          line('Call', 'ordered', 1),
          line('Email', 'ordered', 1),
          line('Tuesday', 'unchecked'),
          line('Shop', 'ordered', 1),
          line('Wednesday', 'checked'),
          line('Cook', 'ordered', 1),
        ],
      }),
    );

    expect(find.text('a.'), findsNWidgets(3));
    expect(find.text('b.'), findsOneWidget);
    expect(find.text('c.'), findsNothing);
  });

  testWidgets('a numbered list goes on past a quote and code, and from 1 again '
      'after an empty line', (tester) async {
    final (state, _) = await pumpEditor(
      tester,
      content: jsonEncode({
        'ops': [
          line('Install', 'ordered'),
          {
            'insert': 'npm install\n',
            'attributes': {'code-block': true},
          },
          line('Check', 'ordered'),
          {
            'insert': 'It takes a minute\n',
            'attributes': {'blockquote': true},
          },
          line('Start', 'ordered'),
          line(''),
          line('Milk', 'ordered'),
        ],
      }),
    );

    void expectNumbers(Map<String, int> counts) {
      for (final MapEntry(key: marker, value: count) in counts.entries) {
        expect(find.text(marker), findsNWidgets(count), reason: marker);
      }
    }

    expectNumbers({'1.': 2, '2.': 1, '3.': 1, '4.': 0});

    state.controller.replaceText(0, 0, 'Download\n', null);
    await tester.pump();

    expectNumbers({'1.': 2, '2.': 1, '3.': 1, '4.': 1});
  });

  testWidgets('a change repaints the highlights in its own frame', (
    tester,
  ) async {
    const marked =
        '{"ops":[{"insert":"Draft the "},'
        '{"insert":"release notes","attributes":{"highlight":"green"}},'
        '{"insert":"\\n"}]}';
    final (state, _) = await pumpEditor(tester, content: marked);

    state.controller.replaceText(0, 0, 'x', null);
    await tester.pump();

    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('formatting at the caret reads from the controller', (
    tester,
  ) async {
    final (state, _) = await pumpEditor(tester, content: _boldNote);
    state.focusEnd();
    await tester.pump();
    expect(state.controller.isOn(Attribute.bold), isFalse);

    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 2),
      ChangeSource.local,
    );
    await tester.pump();
    expect(state.controller.isOn(Attribute.bold), isTrue);
  });

  testWidgets('a tap on a link reports the whole link', (tester) async {
    final links = <EditorLink>[];
    await pumpEditor(tester, content: _linkNote, onLinkTap: links.add);

    final text = tester.getTopLeft(find.text('site end', findRichText: true));
    await tester.tapAt(text + const Offset(8, 10));
    await tester.pump(const Duration(seconds: 1));

    expect(links, hasLength(1));
    expect(links.single.url, 'https://example.com');
    expect(links.single.start, 0);
    expect(links.single.length, 4);
  });

  testWidgets('a link in two formats is still one link', (tester) async {
    const splitLink =
        '{"ops":[{"insert":"si","attributes":{"link":"https://example.com","bold":true}},'
        '{"insert":"te","attributes":{"link":"https://example.com"}},'
        '{"insert":" end\\n"}]}';
    final links = <EditorLink>[];
    await pumpEditor(tester, content: splitLink, onLinkTap: links.add);

    final text = tester.getTopLeft(find.text('site end', findRichText: true));
    await tester.tapAt(text + const Offset(24, 10));
    await tester.pump(const Duration(seconds: 1));

    expect(links, hasLength(1));
    expect(links.single.start, 0);
    expect(links.single.length, 4);
  });

  group('after the bold word before it in the line is deleted', () {
    const note =
        '{"ops":[{"insert":"Bold","attributes":{"bold":true}},'
        '{"insert":" and "},'
        '{"insert":"site","attributes":{"link":"https://example.com"}},'
        '{"insert":" end\\n"}]}';

    void deleteBoldWord(RichTextEditorState state) => state.controller
        .replaceText(0, 4, '', const TextSelection.collapsed(offset: 0));

    testWidgets('a tapped link is still the whole link', (tester) async {
      final links = <EditorLink>[];
      final (state, _) = await pumpEditor(
        tester,
        content: note,
        onLinkTap: links.add,
      );
      Future<void> tapLink() async {
        final start = state.getPlainText().indexOf('site');
        final editor = tester
            .state<QuillRawEditorState>(find.byType(QuillRawEditor))
            .renderEditor;
        final caret = editor.getLocalRectForCaret(
          TextPosition(offset: start + 2),
        );
        await tester.tapAt(editor.localToGlobal(caret.center));
        await tester.pump(const Duration(seconds: 1));
      }

      await tapLink();
      deleteBoldWord(state);
      await tester.pump();
      await tapLink();

      expect(
        [for (final link in links) (link.start, link.length)],
        [(9, 4), (5, 4)],
      );
    });

    testWidgets('Copy takes the selected words', (tester) async {
      final (state, _) = await pumpEditor(tester, content: note);
      final controller = state.controller;
      void copy(int start, int end) {
        controller.updateSelection(
          TextSelection(baseOffset: start, extentOffset: end),
          ChangeSource.local,
        );
        // ignore: experimental_member_use
        controller.clipboardSelection(true);
      }

      copy(5, 8);
      expect(controller.pastePlainText, 'and');
      deleteBoldWord(state);
      copy(1, 4);
      expect(controller.pastePlainText, 'and');
    });
  });

  testWidgets('a link is medium in plain text and keeps the weight of bold '
      'text and headings', (tester) async {
    const link = {'link': 'https://example.com'};
    await pumpEditor(
      tester,
      content: jsonEncode({
        'ops': [
          {'insert': 'plain', 'attributes': link},
          {'insert': ' '},
          {
            'insert': 'strong',
            'attributes': {...link, 'bold': true},
          },
          {'insert': '\n'},
          {'insert': 'title', 'attributes': link},
          {
            'insert': '\n',
            'attributes': {'header': 2},
          },
          {'insert': 'body\n'},
        ],
      }),
    );

    FontWeight? weightOf(String words) {
      FontWeight? weight;
      for (final text in tester.widgetList<RichText>(find.byType(RichText))) {
        void visit(InlineSpan span, TextStyle? outer) {
          if (span is! TextSpan) return;
          final style = outer?.merge(span.style) ?? span.style;
          if (span.text == words) weight = style?.fontWeight;
          for (final child in span.children ?? const <InlineSpan>[]) {
            visit(child, style);
          }
        }

        visit(text.text, null);
      }
      return weight;
    }

    expect(weightOf('plain'), FontWeight.w500);
    expect(weightOf('strong'), FontWeight.w700);
    expect(weightOf('title'), FontWeight.w700);
  });

  testWidgets('a tap past a link reports nothing', (tester) async {
    final links = <EditorLink>[];
    await pumpEditor(tester, content: _linkNote, onLinkTap: links.add);

    final text = tester.getRect(find.text('site end', findRichText: true));
    await tester.tapAt(Offset(text.right - 4, text.top + 10));
    await tester.pump(const Duration(seconds: 1));

    expect(links, isEmpty);
  });

  testWidgets('checkbox tap toggles without focus, selection, or late '
      'notifications', (tester) async {
    const checklist =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"c"},{"insert":"\\n","attributes":{"list":"unchecked"}}]}';
    final (state, focusNode) = await pumpEditor(tester, content: checklist);
    expect(focusNode.hasFocus, isFalse);
    await tester.tap(checkboxSlot(0));
    // On a device, a late controller notification opens the keyboard.
    var lateNotifications = 0;
    state.controller.addListener(() => lateNotifications++);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(state.getPlainText(), 'a\nb\nc');
    expect(state.getContent(), contains('"list":"checked"'));
    expect(lateNotifications, 0);

    await tester.pump(AnchorTokens.motionDurationSinkDelay);
    await tester.pump();
    expect(state.getPlainText(), 'b\nc\na');
    expect(focusNode.hasFocus, isFalse);
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 4),
    );
    expect(state.controller.skipRequestKeyboard, isFalse);
  });

  testWidgets('tap beside the checkbox glyph toggles instead of falling '
      'through to the editor', (tester) async {
    const checklist =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"c"},{"insert":"\\n","attributes":{"list":"unchecked"}}]}';
    final (state, focusNode) = await pumpEditor(
      tester,
      content: checklist,
      sortChecklistItems: false,
    );
    final selectionBefore = state.controller.selection;

    // The box is narrower than its tap target.
    final glyph = tester.getRect(
      find
          .descendant(
            of: checkboxSlot(2),
            matching: find.byType(AnimatedContainer),
          )
          .first,
    );
    await tester.tapAt(Offset(glyph.left - 1, glyph.center.dy));
    await tester.pump();

    expect(state.getContent(), contains('"list":"checked"'));
    expect(state.controller.selection, selectionBefore);
    expect(focusNode.hasFocus, isFalse);

    await tester.tap(find.text('b', findRichText: true));
    await tester.pump();
    expect(state.controller.selection, isNot(selectionBefore));
    // Let the tap recognizer's double-tap window expire.
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a tap at the start of an item goes to its words, not to the '
      'checkbox', (tester) async {
    for (final indent in [0, 1]) {
      final (state, focusNode) = await pumpEditor(
        tester,
        content: jsonEncode({
          'ops': [
            {'insert': 'milk'},
            {
              'insert': '\n',
              'attributes': {
                'list': 'unchecked',
                if (indent > 0) 'indent': indent,
              },
            },
          ],
        }),
      );
      final editor = tester.allRenderObjects.whereType<RenderEditor>().first;
      final start = editor.localToGlobal(
        editor.getLocalRectForCaret(const TextPosition(offset: 0)).center,
      );

      for (final dx in [-3.0, 0.0, 3.0]) {
        state.controller.updateSelection(
          const TextSelection.collapsed(offset: 4),
          ChangeSource.local,
        );
        await tester.pump();
        await tester.tapAt(start + Offset(dx, 0));
        await tester.pump(const Duration(seconds: 1));

        expect(state.checklistCount.checked, 0, reason: '$indent, $dx');
        expect(state.selection.baseOffset, 0, reason: '$indent, $dx');
        expect(focusNode.hasFocus, isTrue);
      }
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a tap in the page margin beside a checkbox ticks it, and only '
      'on its first row', (tester) async {
    final (state, focusNode) = await pumpEditor(
      tester,
      sortChecklistItems: false,
      content: jsonEncode({
        'ops': [
          {'insert': 'words ' * 40},
          {
            'insert': '\n',
            'attributes': {'list': 'unchecked'},
          },
          {'insert': 'inner'},
          {
            'insert': '\n',
            'attributes': {'list': 'unchecked', 'indent': 1},
          },
          {'insert': 'plain\n'},
        ],
      }),
    );
    final editor = tester.allRenderObjects.whereType<RenderEditor>().first;
    Offset besideRow(int offset) => editor.localToGlobal(
      Offset(
        -8,
        editor.getLocalRectForCaret(TextPosition(offset: offset)).center.dy,
      ),
    );

    state.tapBeside(besideRow(0));
    await tester.pump(const Duration(seconds: 1));
    expect(state.checklistCount.checked, 1);
    expect(focusNode.hasFocus, isFalse);
    state.tapBeside(besideRow(0));
    await tester.pump(const Duration(seconds: 1));
    expect(state.checklistCount.checked, 0);

    for (final offset in [200, 242, 248]) {
      state.tapBeside(besideRow(offset));
      await tester.pump(const Duration(seconds: 1));
      expect(state.checklistCount.checked, 0, reason: '$offset');
      expect(focusNode.hasFocus, isTrue);
    }
  });

  testWidgets('the box takes taps 44 wide, the page margin included, over its '
      'whole line, and a tick pops only the check mark', (tester) async {
    const checklist =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"unchecked"}}]}';
    final (state, _) = await pumpEditor(
      tester,
      content: checklist,
      sortChecklistItems: false,
    );

    final target = tester.getRect(checkboxSlot(1));
    final first = tester.getRect(checkboxSlot(0));
    expect(
      target.width + AnchorTokens.spaceGutterPhone,
      AnchorTokens.sizeTargetTouch,
    );
    expect(target.top, moreOrLessEquals(first.bottom, epsilon: 0.1));

    await tester.tapAt(Offset(target.right - 2, target.top + 1));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(state.getContent(), contains('"list":"checked"'));

    final scales = find.descendant(
      of: checkboxSlot(1),
      matching: find.byType(Transform),
    );
    expect(scales, findsOneWidget);
    expect(
      find.descendant(of: scales, matching: find.byType(Icon)),
      findsOneWidget,
    );
    expect(tester.widget<Transform>(scales).transform.entry(0, 0), lessThan(1));
    await tester.pump(AnchorTokens.motionDurationTick);
    expect(
      tester.widget<Transform>(scales).transform.entry(0, 0),
      moreOrLessEquals(1),
    );
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('checkbox tap repaints the editor and stays tappable', (
    tester,
  ) async {
    const checklist =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"c"},{"insert":"\\n","attributes":{"list":"unchecked"}}]}';
    final (state, _) = await pumpEditor(tester, content: checklist);

    List<bool?> renderedChecks() => [
      for (var i = 0; i < 3; i++)
        tester.widget<Semantics>(checkboxSlot(i)).properties.checked,
    ];

    await tester.tap(checkboxSlot(0));
    await tester.pump();
    expect(renderedChecks(), [true, false, false]);
    await tester.pump(AnchorTokens.motionDurationSinkDelay);
    expect(renderedChecks(), [false, false, true]);

    await tester.tap(checkboxSlot(2));
    await tester.pump();
    await tester.pump(AnchorTokens.motionDurationSinkDelay);
    expect(renderedChecks(), [false, false, false]);
    expect(state.getPlainText(), 'b\nc\na');
    expect(state.getContent(), isNot(contains('"list":"checked"')));
  });

  testWidgets('checkbox tap preserves scroll position in a long list', (
    tester,
  ) async {
    final ops = [
      for (var i = 0; i < 40; i++) ...[
        {'insert': 'item $i'},
        {
          'insert': '\n',
          'attributes': {'list': 'unchecked'},
        },
      ],
    ];
    await pumpEditor(tester, content: jsonEncode({'ops': ops}));

    final scrollController = tester
        .widget<RichTextEditor>(find.byType(RichTextEditor))
        .scrollController;
    scrollController.jumpTo(200);
    await tester.pump();

    await tester.tap(checkboxSlot(10));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));

    expect(scrollController.offset, 200);
  });

  group('quick taps on checkboxes', () {
    const phones = TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    });
    const checklist =
        '{"ops":[{"insert":"Trip to town\\nBread"},'
        '{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"Milk"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"Eggs"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"Tea"},{"insert":"\\n","attributes":{"list":"checked"}}]}';
    const caret = TextSelection.collapsed(offset: 15);
    const quickly = Duration(milliseconds: 60);
    // A held finger reaches the editor's own recognizer before it lifts.
    const held = Duration(milliseconds: 160);

    int checkedIn(RichTextEditorState state) =>
        '"list":"checked"'.allMatches(state.getContent()).length;

    Future<void> press(
      WidgetTester tester,
      Offset place, {
      Duration hold = Duration.zero,
    }) async {
      final finger = await tester.startGesture(place);
      await tester.pump(hold);
      await finger.up();
      await tester.pump(quickly);
    }

    Offset wordOf(WidgetTester tester, String word) =>
        tester.getTopLeft(find.text(word, findRichText: true)) +
        const Offset(10, 10);

    Future<RichTextEditorState> pumpList(
      WidgetTester tester, {
      required bool isEditing,
    }) async {
      final (state, focusNode) = await pumpEditor(tester, content: checklist);
      if (isEditing) focusNode.requestFocus();
      state.controller.updateSelection(caret, ChangeSource.local);
      await tester.pump(const Duration(seconds: 1));
      return state;
    }

    Future<void> expectNothingSelected(
      WidgetTester tester,
      RichTextEditorState state,
    ) async {
      expect(state.controller.selection, caret);
      await tester.pump(const Duration(seconds: 1));
      expect(state.controller.selection.isCollapsed, isTrue);
      expect(find.byType(EditorTextMenu), findsNothing);
    }

    testWidgets('leave the caret where it is', (tester) async {
      final state = await pumpList(tester, isEditing: true);

      await press(tester, tester.getCenter(checkboxSlot(1)));

      expect(checkedIn(state), 2);
      await expectNothingSelected(tester, state);
    }, variant: phones);

    for (final isEditing in [false, true]) {
      final mode = isEditing ? 'editing' : 'reading';

      testWidgets('tick each one and select nothing, $mode', (tester) async {
        final state = await pumpList(tester, isEditing: isEditing);

        await press(tester, tester.getCenter(checkboxSlot(2)));
        await press(tester, tester.getCenter(checkboxSlot(1)));
        await press(tester, tester.getCenter(checkboxSlot(0)), hold: held);

        expect(checkedIn(state), 4);
        await expectNothingSelected(tester, state);
      }, variant: phones);
    }

    testWidgets('let the next tap put the caret in the text', (tester) async {
      final state = await pumpList(tester, isEditing: true);

      await press(tester, tester.getCenter(checkboxSlot(0)));
      await press(tester, wordOf(tester, 'Milk'));

      expect(state.controller.selection.isCollapsed, isTrue);
      expect(
        state.controller.selection.start,
        inInclusiveRange(
          state.getPlainText().indexOf('Milk'),
          state.getPlainText().indexOf('Milk') + 'Milk'.length,
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }, variant: phones);

    testWidgets('leave a double tap to select a word', (tester) async {
      final state = await pumpList(tester, isEditing: true);

      await press(tester, tester.getCenter(checkboxSlot(0)));
      await tester.pump(const Duration(seconds: 1));
      await press(tester, wordOf(tester, 'Milk'));
      await press(tester, wordOf(tester, 'Milk'));

      expect(
        state.controller.selection.textInside(
          state.controller.document.toPlainText(),
        ),
        'Milk',
      );
      await tester.pump(const Duration(seconds: 1));
    }, variant: phones);
  });

  group('external content sync', () {
    const checklist =
        '{"ops":[{"insert":"a"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
        '{"insert":"c"},{"insert":"\\n","attributes":{"list":"unchecked"}}]}';

    Future<(RichTextEditorState, FocusNode, void Function(String))> pumpHost(
      WidgetTester tester, {
      String content = _shortNote,
      VoidCallback? onChanged,
    }) async {
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      var current = content;
      late StateSetter rebuild;
      await tester.pumpWidget(
        wrap(
          (scroll) => StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return RichTextEditor(
                initialContent: current,
                focusNode: focusNode,
                onChanged: onChanged,
                scrollController: scroll,
                palette: palette,
              );
            },
          ),
        ),
      );
      await tester.pump();
      final state = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );
      return (state, focusNode, (next) => rebuild(() => current = next));
    }

    testWidgets('reload replaces the document without focus or onChanged', (
      tester,
    ) async {
      var changes = 0;
      final (state, focusNode, setContent) = await pumpHost(
        tester,
        onChanged: () => changes++,
      );
      expect(state.getPlainText(), 'hi');

      setContent('{"ops":[{"insert":"hello world\\n"}]}');
      await tester.pump();
      await tester.pump();

      expect(state.getPlainText(), 'hello world');
      expect(find.text('hello world', findRichText: true), findsOneWidget);
      expect(changes, 0);
      expect(focusNode.hasFocus, isFalse);
      expect(state.controller.skipRequestKeyboard, isFalse);
    });

    testWidgets('rebuild with equivalent content leaves the editor untouched', (
      tester,
    ) async {
      var changes = 0;
      final (state, _, setContent) = await pumpHost(
        tester,
        onChanged: () => changes++,
      );
      final docBefore = state.controller.document;

      // Same delta, different JSON string.
      setContent('{"ops": [{"insert": "hi\\n"}]}');
      await tester.pump();

      expect(identical(state.controller.document, docBefore), isTrue);
      expect(changes, 0);
    });

    testWidgets('editing keeps working after a reload: onChanged and '
        'checklist sorting are rebound to the new document', (tester) async {
      var changes = 0;
      final (state, _, setContent) = await pumpHost(
        tester,
        onChanged: () => changes++,
      );

      setContent(checklist);
      // The new text is applied after the frame that brings it.
      await tester.pump();
      await tester.pump();
      expect(changes, 0);

      await tester.tap(checkboxSlot(0));
      await tester.pump();
      await tester.pump(AnchorTokens.motionDurationSinkDelay);

      expect(state.getPlainText(), 'b\nc\na');
      expect(state.getContent(), contains('"list":"checked"'));
      expect(changes, greaterThan(0));
    });

    testWidgets('the caret stays at the same words', (tester) async {
      const before = 'Milk\nBread\n';
      String note(String text) => jsonEncode({
        'ops': [
          {'insert': text},
        ],
      });
      for (final (after, caret) in [
        ('Eggs\nMilk\nBread\n', 9),
        ('Milk\nBread\nEggs\n', 4),
        ('Milk and tea\nBread\n', 4),
        ('ilk\nBread\n', 3),
        ('Bread\n', 0),
      ]) {
        final (state, _, setContent) = await pumpHost(
          tester,
          content: note(before),
        );
        state.controller.updateSelection(
          const TextSelection.collapsed(offset: 4),
          ChangeSource.local,
        );
        await tester.pump();

        setContent(note(after));
        await tester.pump();
        await tester.pump();

        expect(
          state.controller.selection,
          TextSelection.collapsed(offset: caret),
          reason: after,
        );
        expect(state.selection, state.controller.selection, reason: after);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('selection is clamped when the reloaded document is shorter', (
      tester,
    ) async {
      final (state, _, setContent) = await pumpHost(
        tester,
        content: '{"ops":[{"insert":"a long first line\\n"}]}',
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 15),
        ChangeSource.local,
      );
      await tester.pump();

      setContent('{"ops":[{"insert":"ab\\n"}]}');
      await tester.pump();

      expect(state.controller.selection.extentOffset, 2);
      expect(
        state.controller.selection.extentOffset,
        lessThan(state.controller.document.length),
      );
    });
  });

  group('pasting an address', () {
    Future<bool> paste(
      WidgetTester tester,
      RichTextEditorState state,
      String text,
    ) async {
      // ignore: experimental_member_use
      ClipboardServiceProvider.setInstance(_OtherAppClipboard(null));
      // ignore: experimental_member_use
      addTearDown(ClipboardServiceProvider.setInstanceToDefault);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async =>
            call.method == 'Clipboard.getData' ? {'text': text} : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final onPaste =
          // ignore: experimental_member_use
          state.controller.config.clipboardConfig!.onClipboardPaste!;
      final handled = await onPaste();
      await tester.pump();
      return handled;
    }

    testWidgets('at the caret inserts it as a link', (tester) async {
      final (state, _) = await pumpEditor(tester);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );

      expect(await paste(tester, state, ' https://example.com '), isTrue);

      expect(state.getPlainText(), 'hihttps://example.com');
      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'hi'},
        {
          'insert': 'https://example.com',
          'attributes': {'link': 'https://example.com'},
        },
        {'insert': '\n'},
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 21),
      );
    });

    testWidgets('over selected words links them', (tester) async {
      final (state, _) = await pumpEditor(tester);
      state.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 2),
        ChangeSource.local,
      );

      expect(await paste(tester, state, 'www.example.com'), isTrue);

      expect(state.getPlainText(), 'hi');
      expect(jsonDecode(state.getContent())['ops'], [
        {
          'insert': 'hi',
          'attributes': {'link': 'https://www.example.com'},
        },
        {'insert': '\n'},
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 2),
      );
    });

    testWidgets('over a selected address takes its place', (tester) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"See "},{"insert":"https://old.example.com",'
            '"attributes":{"link":"https://old.example.com"}},'
            '{"insert":" today\\n"}]}',
      );
      state.controller.updateSelection(
        const TextSelection(baseOffset: 4, extentOffset: 27),
        ChangeSource.local,
      );

      expect(await paste(tester, state, 'https://new.example.com/a'), isTrue);

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'See '},
        {
          'insert': 'https://new.example.com/a',
          'attributes': {'link': 'https://new.example.com/a'},
        },
        {'insert': ' today\n'},
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 29),
      );

      state.controller.undo();
      await tester.pump();
      expect(state.getPlainText(), 'See https://old.example.com today');
    });

    testWidgets('over a bare address that is its own link takes its place, '
        'and over other linked words keeps them', (tester) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"example.com",'
            '"attributes":{"link":"https://example.com"}},{"insert":" and "},'
            '{"insert":"Node.js","attributes":{"link":"https://nodejs.org"}},'
            '{"insert":"\\n"}]}',
      );
      state.controller.updateSelection(
        const TextSelection(baseOffset: 16, extentOffset: 23),
        ChangeSource.local,
      );
      expect(await paste(tester, state, 'https://new.example.com'), isTrue);
      state.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 11),
        ChangeSource.local,
      );
      expect(await paste(tester, state, 'https://new.example.com'), isTrue);

      expect(jsonDecode(state.getContent())['ops'], [
        {
          'insert': 'https://new.example.com',
          'attributes': {'link': 'https://new.example.com'},
        },
        {'insert': ' and '},
        {
          'insert': 'Node.js',
          'attributes': {'link': 'https://new.example.com'},
        },
        {'insert': '\n'},
      ]);
    });

    testWidgets('starting with www. keeps its words and links over https', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );

      expect(await paste(tester, state, 'www.example.com/a'), isTrue);

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'hi'},
        {
          'insert': 'www.example.com/a',
          'attributes': {'link': 'https://www.example.com/a'},
        },
        {'insert': '\n'},
      ]);
    });

    testWidgets('puts in other text as words', (tester) async {
      final (state, _) = await pumpEditor(tester);

      for (final text in ['just words', 'example.com', 'see www.example.com']) {
        expect(await paste(tester, state, ' $text'), isTrue, reason: text);
      }

      expect(state.controller.document.toDelta().toJson(), [
        {'insert': ' just words example.com see www.example.comhi\n'},
      ]);
    });

    testWidgets('puts an address in code as code', (tester) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"let a"},'
            '{"insert":"\\n","attributes":{"code-block":true}}]}',
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        ChangeSource.local,
      );

      expect(await paste(tester, state, ' = www.example.com'), isTrue);
      expect(await paste(tester, state, 'https://example.com'), isTrue);

      expect(state.controller.document.toDelta().toJson(), [
        {'insert': 'let a = www.example.comhttps://example.com'},
        {
          'insert': '\n',
          'attributes': {'code-block': true},
        },
      ]);
    });
  });

  group('Paste from the text menu', () {
    const packing =
        '{"ops":[{"insert":"Pack the "},'
        '{"insert":"blue","attributes":{"bold":true}},'
        '{"insert":" umbrella\\nnext line\\n"}]}';

    void copyElsewhere(WidgetTester tester, {String? text, String? html}) {
      String? copied = text;
      // ignore: experimental_member_use
      ClipboardServiceProvider.setInstance(_OtherAppClipboard(html));
      // ignore: experimental_member_use
      addTearDown(ClipboardServiceProvider.setInstanceToDefault);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = (call.arguments as Map)['text'] as String?;
          }
          if (call.method == 'Clipboard.getData') {
            return copied == null ? null : {'text': copied};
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
    }

    Future<void> paste(WidgetTester tester, RichTextEditorState state) async {
      // ignore: experimental_member_use
      await state.controller.clipboardPaste();
      await tester.pump();
    }

    testWidgets('over selected words leaves the caret after the pasted '
        'words', (tester) async {
      final (state, _) = await pumpEditor(tester, content: packing);
      copyElsewhere(tester, text: 'red and green');
      state.controller.updateSelection(
        const TextSelection(baseOffset: 9, extentOffset: 13),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(
        state.getPlainText(),
        'Pack the red and green umbrella\nnext line',
      );
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 22),
      );
    });

    testWidgets('at the caret leaves the caret after the pasted words', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester, content: packing);
      copyElsewhere(tester, text: 'only ');
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(state.getPlainText(), 'Pack only the blue umbrella\nnext line');
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 10),
      );
    });

    testWidgets('of words copied in the note keeps their formatting and '
        'leaves the caret after them', (tester) async {
      final (state, _) = await pumpEditor(tester, content: packing);
      copyElsewhere(tester);
      state.controller.updateSelection(
        const TextSelection(baseOffset: 5, extentOffset: 13),
        ChangeSource.local,
      );
      // ignore: experimental_member_use
      state.controller.clipboardSelection(true);
      state.controller.updateSelection(
        const TextSelection(baseOffset: 14, extentOffset: 22),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'Pack the '},
        {
          'insert': 'blue',
          'attributes': {'bold': true},
        },
        {'insert': ' the '},
        {
          'insert': 'blue',
          'attributes': {'bold': true},
        },
        {'insert': '\nnext line\n'},
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 22),
      );
    });

    Future<void> copyAndPaste(
      WidgetTester tester,
      RichTextEditorState state, {
      required int from,
      required int to,
      required int at,
    }) async {
      copyElsewhere(tester);
      state.controller.updateSelection(
        TextSelection(baseOffset: from, extentOffset: to),
        ChangeSource.local,
      );
      // ignore: experimental_member_use
      state.controller.clipboardSelection(true);
      state.controller.updateSelection(
        TextSelection.collapsed(offset: at),
        ChangeSource.local,
      );
      await paste(tester, state);
    }

    testWidgets('of items copied in the note makes an empty line and the ones '
        'after it items too', (tester) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"one"},'
            '{"insert":"\\n","attributes":{"list":"bullet"}},{"insert":"two"},'
            '{"insert":"\\n","attributes":{"list":"bullet"}},{"insert":"\\n"}]}',
      );

      await copyAndPaste(tester, state, from: 0, to: 7, at: 8);

      expect(state.controller.document.toDelta().toJson(), [
        for (final word in ['one', 'two', 'one', 'two']) ...[
          {'insert': word},
          {
            'insert': '\n',
            'attributes': {'list': 'bullet'},
          },
        ],
      ]);
    });

    testWidgets('of the end of a line copied in the note puts in its words', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"Big title"},'
            '{"insert":"\\n","attributes":{"header":1}},{"insert":"a  b\\n"}]}',
      );

      await copyAndPaste(tester, state, from: 4, to: 10, at: 12);

      expect(state.getPlainText(), 'Big title\na title b');
    });

    testWidgets('of whole lines copied in the note puts them above the line at '
        'the caret as they were', (tester) async {
      const lines =
          '{"insert":"Title"},{"insert":"\\n","attributes":{"header":1}},'
          '{"insert":"Body\\n"},';
      const quote =
          '{"insert":"Quote"},'
          '{"insert":"\\n","attributes":{"blockquote":true}}';
      final (state, _) = await pumpEditor(
        tester,
        content: '{"ops":[$lines$quote]}',
      );

      await copyAndPaste(tester, state, from: 0, to: 11, at: 11);

      expect(
        state.controller.document.toDelta().toJson(),
        Document.fromJson(
          jsonDecode('[$lines$lines$quote]') as List,
        ).toDelta().toJson(),
      );
    });

    testWidgets('of lines of different kinds copied in the note keeps the '
        'plain ones', (tester) async {
      const lines =
          '{"insert":"one"},{"insert":"\\n","attributes":{"list":"bullet"}},'
          '{"insert":"two\\nend';
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[$lines\\n"},'
            '{"insert":"\\n","attributes":{"list":"bullet"}}]}',
      );

      await copyAndPaste(tester, state, from: 0, to: 11, at: 12);

      expect(
        state.controller.document.toDelta().toJson(),
        Document.fromJson(
          jsonDecode('[$lines\\n"},$lines\\n"}]') as List,
        ).toDelta().toJson(),
      );
    });

    testWidgets('of plain lines copied in the note into a list makes items', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"one\\ntwo\\n"},'
            '{"insert":"\\n","attributes":{"list":"unchecked"}}]}',
      );

      await copyAndPaste(tester, state, from: 0, to: 7, at: 8);

      expect(state.controller.document.toDelta().toJson(), [
        for (final word in ['one\ntwo\none', 'two']) ...[
          {'insert': word},
          {
            'insert': '\n',
            'attributes': {'list': 'unchecked'},
          },
        ],
      ]);
    });

    testWidgets('of a line break copied in the note adds a line', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester, content: packing);

      await copyAndPaste(tester, state, from: 22, to: 23, at: 4);

      expect(state.getPlainText(), 'Pack\n the blue umbrella\nnext line');
    });

    testWidgets('of formatted text from another app keeps only the formats a '
        'note has', (tester) async {
      final (state, _) = await pumpEditor(tester);
      copyElsewhere(
        tester,
        text: 'bold red site',
        html:
            '<b>bold</b> <span style="color:red;font-size:30px">red</span> '
            '<a href="https://example.com">site</a> '
            '<a href="javascript:alert(1)">trap</a>'
            '<img src="https://example.com/a.png">',
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'hi'},
        {
          'insert': 'bold',
          'attributes': {'bold': true},
        },
        {'insert': ' red '},
        {
          'insert': 'site',
          'attributes': {'link': 'https://example.com'},
        },
        {'insert': ' trap\n'},
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 20),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('of paragraphs from another app keeps them apart, and one '
        'Undo takes them out', (tester) async {
      final (state, _) = await pumpEditor(tester, content: packing);
      copyElsewhere(
        tester,
        text: 'one\n\ntwo',
        html: '<p>one</p><p><b>two</b></p><ul><li>three</li></ul>',
      );
      state.controller.updateSelection(
        const TextSelection(baseOffset: 9, extentOffset: 13),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'Pack the one\n'},
        {
          'insert': 'two',
          'attributes': {'bold': true},
        },
        {'insert': '\nthree'},
        {
          'insert': '\n',
          'attributes': {'list': 'bullet'},
        },
        {'insert': ' umbrella\nnext line\n'},
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 23),
      );

      state.controller.undo();
      await tester.pump();

      expect(jsonDecode(state.getContent()), jsonDecode(packing));
      expect(state.controller.hasUndo, isFalse);
    });

    testWidgets('of formatted text into a code block puts in its plain text', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"let a"},'
            '{"insert":"\\n","attributes":{"code-block":true}}]}',
      );
      copyElsewhere(tester, text: ' = b', html: '<b> = b</b><p>more</p>');
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'let a = b'},
        {
          'insert': '\n',
          'attributes': {'code-block': true},
        },
      ]);
    });

    testWidgets('puts in the plain text when the formatted text can\'t be '
        'read', (tester) async {
      final (state, _) = await pumpEditor(tester);
      copyElsewhere(tester, text: ' there', html: '<b>there</b>');
      // ignore: experimental_member_use
      ClipboardServiceProvider.setInstance(_OtherAppClipboard.unreadable());
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(state.getPlainText(), 'hi there');
      expect(tester.takeException(), isNull);
    });

    testWidgets('of an empty clipboard leaves the selected words', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester, content: packing);
      copyElsewhere(tester, text: '');
      const selected = TextSelection(baseOffset: 9, extentOffset: 13);
      state.controller.updateSelection(selected, ChangeSource.local);

      await paste(tester, state);

      expect(jsonDecode(state.getContent()), jsonDecode(packing));
      expect(state.controller.selection, selected);
    });

    testWidgets('still has its text after a Copy with nothing selected', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester);
      copyElsewhere(tester, text: ' there');
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );

      // ignore: experimental_member_use
      state.controller.clipboardSelection(true);
      await paste(tester, state);

      expect(state.getPlainText(), 'hi there');
    });

    testWidgets('of only a picture changes nothing', (tester) async {
      final (state, _) = await pumpEditor(tester);
      copyElsewhere(tester, html: '<img src="https://example.com/a.png">');
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );

      await paste(tester, state);

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'hi\n'},
      ]);
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 2),
      );
    });
  });

  group('content the app can\'t show', () {
    String noteWith(Object embed) => jsonEncode({
      'ops': [
        {'insert': 'see '},
        {'insert': embed},
        {'insert': ' here\n'},
      ],
    });

    testWidgets('shows as a label in the text', (tester) async {
      for (final (embed, label) in [
        ({'image': 'https://example.com/a.png'}, 'Picture'),
        ({'video': 'https://example.com/a.mp4'}, 'Video'),
        ({'formula': 'e=mc^2'}, 'Unsupported content'),
      ]) {
        await pumpEditor(tester, content: noteWith(embed));
        await tester.pump();

        expect(tester.takeException(), isNull, reason: label);
        expect(find.text(label), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('shows as a label that grows with the text', (tester) async {
      Future<double> heightAt(double scale) async {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await pumpEditor(
          tester,
          content: noteWith({'image': 'https://example.com/a.png'}),
        );
        final height = tester.getRect(find.text('Picture')).height;
        await tester.pumpWidget(const SizedBox());
        return height;
      }

      final height = await heightAt(1);
      expect(await heightAt(2), closeTo(height * 2, 1));
    });

    testWidgets('stays in the note as it came', (tester) async {
      final content = noteWith({'image': 'https://example.com/a.png'});
      final (state, _) = await pumpEditor(tester, content: content);

      state.controller.replaceText(
        0,
        0,
        'now ',
        const TextSelection.collapsed(offset: 4),
      );
      await tester.pump();

      expect(jsonDecode(state.getContent())['ops'], [
        {'insert': 'now see '},
        {
          'insert': {'image': 'https://example.com/a.png'},
        },
        {'insert': ' here\n'},
      ]);
    });

    testWidgets('is deleted like one letter', (tester) async {
      final (state, _) = await pumpEditor(
        tester,
        content: noteWith({'image': 'https://example.com/a.png'}),
      );

      state.controller.replaceText(
        4,
        1,
        '',
        const TextSelection.collapsed(offset: 4),
      );
      await tester.pump();

      expect(state.getPlainText(), 'see  here');
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a plain-text note opens with its text as paragraphs', (
    tester,
  ) async {
    final (state, _) = await pumpEditor(tester, content: 'milk\neggs');

    expect(state.getPlainText(), 'milk\neggs');
    expect(find.text('milk', findRichText: true), findsOneWidget);
    expect(state.matchesContent('milk\neggs'), isTrue);
  });

  testWidgets('a delta stored as the bare list opens too', (tester) async {
    final (state, _) = await pumpEditor(
      tester,
      content: '[{"insert":"hi there\\n"}]',
    );

    expect(state.getPlainText(), 'hi there');
  });

  group('commands for the writing tools', () {
    testWidgets('setLink links the words in a range, or inserts at the '
        'caret', (tester) async {
      final (state, _) = await pumpEditor(tester);

      state.setLink(
        const TextRange(start: 0, end: 2),
        'Our site',
        'https://example.com',
      );
      await tester.pump();
      expect(state.getPlainText(), 'Our site');

      state.setLink(
        const TextRange.collapsed(8),
        ' more',
        'https://example.org',
      );
      await tester.pump();

      expect(jsonDecode(state.getContent())['ops'], [
        {
          'insert': 'Our site',
          'attributes': {'link': 'https://example.com'},
        },
        {
          'insert': ' more',
          'attributes': {'link': 'https://example.org'},
        },
        {'insert': '\n'},
      ]);
      expect(state.selection, const TextSelection.collapsed(offset: 13));
    });

    group('Link keeps styles and outer spaces:', () {
      const oldUrl = 'https://example.com';
      const newUrl = 'https://example.org';
      const bold = {'bold': true};
      Map<String, Object> run(String text, [Map<String, Object>? styles]) => {
        'insert': text,
        'attributes': ?styles,
      };

      for (final (name, ops, start, end, opens, text, wanted, caret) in [
        (
          'bold and italic words',
          [
            run('buy '),
            run('oat ', bold),
            run('milk', {'italic': true}),
            run(' now\n'),
          ],
          4,
          12,
          'oat milk',
          null,
          [
            run('buy '),
            run('oat ', {...bold, 'link': newUrl}),
            run('milk', {'italic': true, 'link': newUrl}),
            run(' now\n'),
          ],
          12,
        ),
        (
          'bold words, new text',
          [run('buy '), run('milk', bold), run(' now\n')],
          4,
          8,
          'milk',
          'oat milk',
          [
            run('buy '),
            run('oat milk', {...bold, 'link': newUrl}),
            run(' now\n'),
          ],
          12,
        ),
        (
          'a word with spaces around it, new text',
          [run('buy milk now\n')],
          3,
          9,
          'milk',
          'oat milk',
          [
            run('buy '),
            run('oat milk', {'link': newUrl}),
            run(' now\n'),
          ],
          12,
        ),
        (
          'part of a link',
          [
            run('see '),
            run('our site', {'link': oldUrl}),
            run(' end\n'),
          ],
          4,
          7,
          'our site',
          null,
          [
            run('see '),
            run('our site', {'link': newUrl}),
            run(' end\n'),
          ],
          12,
        ),
        (
          'the word after a link',
          [
            run('site', {'link': oldUrl}),
            run(' end\n'),
          ],
          4,
          8,
          'end',
          null,
          [
            run('site', {'link': oldUrl}),
            run(' '),
            run('end', {'link': newUrl}),
            run('\n'),
          ],
          8,
        ),
        (
          'a link that ends with a space',
          [
            run('site ', {'link': oldUrl}),
            run('end\n'),
          ],
          0,
          4,
          'site ',
          null,
          [
            run('site ', {'link': newUrl}),
            run('end\n'),
          ],
          5,
        ),
        (
          'two lines',
          [run('one\ntwo\n')],
          0,
          7,
          'one\ntwo',
          null,
          [
            run('one', {'link': newUrl}),
            run('\n'),
            run('two', {'link': newUrl}),
            run('\n'),
          ],
          7,
        ),
        (
          'a caret in bold',
          [run('milk', bold), run('\n')],
          4,
          4,
          '',
          'shop',
          [
            run('milk', bold),
            run('shop', {...bold, 'link': newUrl}),
            run('\n'),
          ],
          8,
        ),
      ]) {
        testWidgets(name, (tester) async {
          final (state, _) = await pumpEditor(
            tester,
            content: jsonEncode({'ops': ops}),
          );
          state.controller.updateSelection(
            TextSelection(baseOffset: start, extentOffset: end),
            ChangeSource.local,
          );
          await tester.pump();

          final range = state.selectedLink?.range ?? state.selectedWords;
          expect(state.textIn(range), opens);
          state.setLink(range, text ?? opens, newUrl);
          await tester.pump();

          expect(jsonDecode(state.getContent())['ops'], wanted);
          expect(state.selection, TextSelection.collapsed(offset: caret));

          state.controller.undo();
          await tester.pump();
          expect(jsonDecode(state.getContent())['ops'], ops);
        });
      }
    });

    testWidgets('removeLink keeps the words and drops the address', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester, content: _linkNote);

      state.removeLink(
        const EditorLink(
          url: 'https://example.com',
          start: 0,
          length: 4,
          rect: Rect.zero,
        ),
      );
      await tester.pump();

      expect(state.getPlainText(), 'site end');
      expect(state.getContent(), isNot(contains('link')));
    });

    testWidgets('textIn reads a range, and nothing for a caret', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester, content: _linkNote);

      expect(state.textIn(const TextRange(start: 5, end: 8)), 'end');
      expect(state.textIn(const TextRange.collapsed(3)), '');
    });

    testWidgets('applyLineKind adds a line at the end when nothing is '
        'being edited', (tester) async {
      final (state, focusNode) = await pumpEditor(tester);

      state.applyLineKind(LineKind.checklist);
      await tester.pump();

      expect(focusNode.hasFocus, isTrue);
      expect(state.getPlainText(), 'hi');
      expect(state.getContent(), contains('"list":"unchecked"'));
      expect(state.controller.document.toPlainText(), 'hi\n\n');

      state.applyLineKind(LineKind.bullet);
      await tester.pump();
      expect(state.controller.lineKind, LineKind.bullet);
      expect(state.controller.document.toPlainText(), 'hi\n\n');
    });

    testWidgets('a new item after a checklist is an open item too', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"Milk"},{"insert":"\\n","attributes":'
            '{"list":"unchecked"}},{"insert":"Eggs"},{"insert":"\\n",'
            '"attributes":{"list":"unchecked"}}]}',
      );

      state.applyLineKind(LineKind.checklist);
      await tester.pump();

      final lines = parseDocumentLines(state.controller.document);
      expect(state.controller.document.toPlainText(), 'Milk\nEggs\n\n');
      expect(lines.map((line) => line.listType), [
        'unchecked',
        'unchecked',
        'unchecked',
      ]);
      expect(state.controller.selection.baseOffset, lines.last.startOffset);
    });

    testWidgets('a new item goes above the checked items at the end', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"Milk"},{"insert":"\\n","attributes":'
            '{"list":"unchecked"}},{"insert":"Eggs"},{"insert":"\\n",'
            '"attributes":{"list":"checked"}}]}',
      );

      state.applyLineKind(LineKind.checklist);
      await tester.pump();

      final lines = parseDocumentLines(state.controller.document);
      expect(state.controller.document.toPlainText(), 'Milk\n\nEggs\n');
      expect(lines.map((line) => line.listType), [
        'unchecked',
        'unchecked',
        'checked',
      ]);
      expect(state.controller.selection.baseOffset, lines[1].startOffset);
    });

    testWidgets('paintHighlight paints the selected words and keeps them '
        'selected, and clearHighlight takes it off', (tester) async {
      final (state, _) = await pumpEditor(tester);
      const words = TextSelection(baseOffset: 0, extentOffset: 2);
      state.controller.updateSelection(words, ChangeSource.local);
      expect(state.hasSelection, isTrue);

      state.paintHighlight('green');
      expect(state.controller.highlight, 'green');
      expect(state.selection, words);

      state.paintHighlight('pink');
      expect(state.controller.highlight, 'pink');

      state.clearHighlight();
      expect(state.controller.highlight, isNull);
      expect(state.getContent(), isNot(contains('highlight')));
    });

    testWidgets('startLineAtTop adds a line of that kind above the text and '
        'puts the caret on it', (tester) async {
      final (state, focusNode) = await pumpEditor(tester);

      state.startLineAtTop(LineKind.checklist);
      await tester.pump();

      expect(focusNode.hasFocus, isTrue);
      expect(state.controller.document.toPlainText(), '\nhi\n');
      expect(state.selection, const TextSelection.collapsed(offset: 0));
      expect(state.controller.lineKind, LineKind.checklist);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 1),
        ChangeSource.local,
      );
      expect(state.controller.lineKind, LineKind.text);
    });

    testWidgets('startLineAtTop uses an empty first line of text', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"\\n"}]}',
      );

      state.startLineAtTop(LineKind.bullet);
      await tester.pump();

      expect(state.controller.document.toPlainText(), '\n');
      expect(state.controller.lineKind, LineKind.bullet);
    });

    testWidgets('a new line at the top doesn\'t take the first line\'s style', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(
        tester,
        content:
            '{"ops":[{"insert":"Plan"},'
            '{"insert":"\\n","attributes":{"header":1}}]}',
      );

      state.startLineAtTop(LineKind.bullet);
      await tester.pump();

      expect(state.controller.document.toPlainText(), '\nPlan\n');
      expect(state.controller.lineKind, LineKind.bullet);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 2),
        ChangeSource.local,
      );
      expect(state.controller.lineKind, LineKind.h1);
    });

    testWidgets('onSelectionChanged follows the caret, not typing that '
        'keeps it', (tester) async {
      final seen = <TextSelection>[];
      final focusNode = FocusNode();
      addTearDown(focusNode.dispose);
      await tester.pumpWidget(
        wrap(
          (scroll) => RichTextEditor(
            initialContent: _shortNote,
            focusNode: focusNode,
            scrollController: scroll,
            palette: palette,
            onSelectionChanged: seen.add,
          ),
        ),
      );
      final state = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );

      state.controller.formatText(0, 2, Attribute.bold);
      expect(seen, isEmpty);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 1),
        ChangeSource.local,
      );
      expect(seen, [const TextSelection.collapsed(offset: 1)]);
    });

    void type(RichTextEditorState state, int offset, String text) {
      for (var index = 0; index < text.length; index++) {
        state.controller.replaceText(
          offset + index,
          0,
          text[index],
          TextSelection.collapsed(offset: offset + index + 1),
        );
      }
    }

    testWidgets('slashQuery follows a slash while writing, and clearSlash '
        'takes it out', (tester) async {
      final (state, focusNode) = await pumpEditor(tester);
      state.focusEnd();
      await tester.pump();

      type(state, 2, '\n/todo');
      expect(state.slashQuery.value, 'todo');

      state.clearSlash();
      expect(state.slashQuery.value, isNull);
      expect(state.controller.document.toPlainText(), 'hi\n\n');

      type(state, 3, '/x');
      expect(state.slashQuery.value, 'x');
      await tester.pump();
      focusNode.unfocus();
      await tester.pump();
      expect(state.slashQuery.value, isNull);
    });

    testWidgets('clearSlash takes out a space that separates nothing any '
        'more', (tester) async {
      for (final (before, after, left) in [
        ('Tea ', '', 'Tea'),
        ('Tea ', ' now', 'Tea now'),
        ('Tea  ', '', 'Tea '),
        ('Tea ', 'now', 'Tea now'),
        (' ', '', ' '),
        ('', '', ''),
        ('', ' now', ' now'),
      ]) {
        final (state, _) = await pumpEditor(tester);
        state.focusEnd();
        await tester.pump();
        type(state, 2, '\n$before$after');
        final slash = 3 + before.length;
        type(state, slash, '/h3');
        expect(state.slashQuery.value, 'h3', reason: '$before/h3$after');

        state.clearSlash(withSpace: true);

        expect(
          state.controller.document.toPlainText(),
          'hi\n$left\n',
          reason: '$before/h3$after',
        );
        expect(
          state.controller.selection,
          TextSelection.collapsed(offset: 3 + left.length - after.length),
          reason: '$before/h3$after',
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('slashQuery answers only a slash that was typed', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester);
      state.focusEnd();
      await tester.pump();

      state.controller.replaceText(
        2,
        0,
        '\nx /todo',
        const TextSelection.collapsed(offset: 10),
      );
      expect(state.slashQuery.value, isNull);

      type(state, 10, ' /x');
      expect(state.slashQuery.value, 'x');

      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 0),
        ChangeSource.local,
      );
      expect(state.slashQuery.value, isNull);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 13),
        ChangeSource.local,
      );
      expect(state.slashQuery.value, isNull);
    });

    testWidgets('slashQuery answers a slash typed on a list line or a '
        'heading, but not in code', (tester) async {
      const kinds = <String, (Map<String, Object>, bool)>{
        'checklist': ({'list': 'unchecked'}, true),
        'bullet': ({'list': 'bullet'}, true),
        'numbered': ({'list': 'ordered'}, true),
        'heading': ({'header': 1}, true),
        'quote': ({'blockquote': true}, true),
        'code': ({'code-block': true}, false),
      };
      for (final MapEntry(key: kind, value: (attributes, opens))
          in kinds.entries) {
        final (state, _) = await pumpEditor(
          tester,
          content: jsonEncode({
            'ops': [
              {'insert': 'eggs'},
              {'insert': '\n', 'attributes': attributes},
            ],
          }),
        );
        state.focusEnd();
        await tester.pump();

        type(state, 4, ' /b');
        expect(state.slashQuery.value, opens ? 'b' : isNull, reason: kind);
      }
    });

    testWidgets('a space right after the slash closes it', (tester) async {
      final (state, _) = await pumpEditor(tester);
      state.focusEnd();
      await tester.pump();

      type(state, 2, ' /');
      expect(state.slashQuery.value, '');

      type(state, 4, ' ');
      expect(state.slashQuery.value, isNull);
    });

    testWidgets('caretRect waits for a new line to be laid out', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester);
      state.focusEnd();
      await tester.pump();

      state.controller.replaceText(
        2,
        0,
        '\nmore',
        const TextSelection.collapsed(offset: 7),
      );
      expect(state.caretRect(), isNull);

      await tester.pump();
      expect(state.caretRect(), isNotNull);
    });
  });

  testWidgets('Undo of a line joined onto a line of another kind puts the '
      'caret back at its start, and Redo at the join', (tester) async {
    final (state, focusNode) = await pumpEditor(
      tester,
      content:
          '{"ops":[{"insert":"Eggs"},{"insert":"\\n","attributes":{"list":"checked"}},'
          '{"insert":"After\\nlast\\n"}]}',
    );
    focusNode.requestFocus();
    await tester.pump();
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 5),
      ChangeSource.local,
    );
    await tester.pump();

    state.controller.replaceText(
      4,
      1,
      '',
      const TextSelection.collapsed(offset: 4),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(state.getPlainText(), 'EggsAfter\nlast');

    state.controller.undo();
    await tester.pump();
    expect(state.getPlainText(), 'Eggs\nAfter\nlast');
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 5),
    );

    state.controller.redo();
    await tester.pump();
    expect(state.getPlainText(), 'EggsAfter\nlast');
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 4),
    );
    await tester.pump(const Duration(seconds: 1));
  });

  group('Undo and Redo of a change of format only', () {
    const lines = '{"ops":[{"insert":"first\\nsecond\\nthird\\n"}]}';

    Future<RichTextEditorState> startAt(
      WidgetTester tester,
      TextSelection selection,
    ) async {
      final (state, focusNode) = await pumpEditor(tester, content: lines);
      focusNode.requestFocus();
      await tester.pump();
      state.controller.updateSelection(selection, ChangeSource.local);
      await tester.pump();
      return state;
    }

    Object? secondLine(RichTextEditorState state) =>
        ((jsonDecode(state.getContent())['ops'] as List)[1]
            as Map<String, dynamic>)['attributes'];

    testWidgets('of a line style leave the caret where it is', (tester) async {
      const caret = TextSelection.collapsed(offset: 9);
      final state = await startAt(tester, caret);

      state.applyLineStyle(LineKind.checklist);
      await tester.pump();
      expect(secondLine(state), {'list': 'unchecked'});

      state.controller.undo();
      await tester.pump();
      expect(state.getPlainText(), 'first\nsecond\nthird');
      expect(jsonDecode(state.getContent())['ops'], hasLength(1));
      expect(state.controller.selection, caret);

      state.controller.redo();
      await tester.pump();
      expect(secondLine(state), {'list': 'unchecked'});
      expect(state.controller.selection, caret);
    });

    testWidgets('of a text style keep the words selected', (tester) async {
      const words = TextSelection(baseOffset: 6, extentOffset: 12);
      final state = await startAt(tester, words);

      state.controller.formatSelection(Attribute.bold);
      await tester.pump();

      state.controller.undo();
      await tester.pump();
      expect(jsonDecode(state.getContent())['ops'], hasLength(1));
      expect(state.controller.selection, words);

      state.controller.redo();
      await tester.pump();
      expect(state.controller.selection, words);
    });

    testWidgets('Undo of words still puts the caret where they were', (
      tester,
    ) async {
      final state = await startAt(
        tester,
        const TextSelection.collapsed(offset: 5),
      );
      state.controller.replaceText(
        5,
        0,
        ' line',
        const TextSelection.collapsed(offset: 10),
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 20),
        ChangeSource.local,
      );
      await tester.pump();

      state.controller.undo();
      await tester.pump();

      expect(state.getPlainText(), 'first\nsecond\nthird');
      expect(
        state.controller.selection,
        const TextSelection.collapsed(offset: 5),
      );
    });
  });

  group('typing on the keyboard', () {
    Future<void> type(WidgetTester tester, String text) async {
      final editor = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );
      for (final character in text.split('')) {
        final value = editor.controller.plainTextEditingValue;
        final at = value.selection.start;
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: value.text.replaceRange(at, value.selection.end, character),
            selection: TextSelection.collapsed(offset: at + 1),
          ),
        );
        await tester.pump();
      }
    }

    Future<RichTextEditorState> startTyping(
      WidgetTester tester, {
      String content = '{"ops":[{"insert":"\\n"}]}',
    }) async {
      final (state, focusNode) = await pumpEditor(tester, content: content);
      focusNode.requestFocus();
      await tester.pump();
      return state;
    }

    group('after inline code is closed', () {
      Future<QuillController> closeCode(WidgetTester tester) async {
        final state = await startTyping(tester);
        await type(tester, '`npm`');
        return state.controller;
      }

      const code = {
        'insert': 'npm',
        'attributes': {'code': true},
      };

      testWidgets('Enter starts a plain line', (tester) async {
        final controller = await closeCode(tester);

        await type(tester, '\nx');

        expect(controller.document.toDelta().toJson(), [
          code,
          {'insert': '\nx\n'},
        ]);
      });

      testWidgets('Enter inside the code keeps both parts as code', (
        tester,
      ) async {
        final controller = await closeCode(tester);
        controller.updateSelection(
          const TextSelection.collapsed(offset: 1),
          ChangeSource.local,
        );
        await tester.pump();

        await type(tester, '\nx');

        expect(controller.document.toDelta().toJson(), [
          {
            'insert': 'n',
            'attributes': {'code': true},
          },
          {'insert': '\n'},
          {
            'insert': 'xpm',
            'attributes': {'code': true},
          },
          {'insert': '\n'},
        ]);
      });

      testWidgets('Undo and Redo leave plain text to type', (tester) async {
        final controller = await closeCode(tester);

        controller
          ..undo()
          ..redo();
        await tester.pump();
        await type(tester, 'x');

        expect(controller.document.toDelta().toJson(), [
          code,
          {'insert': 'x\n'},
        ]);
      });

      testWidgets('Undo of the plain text after it leaves plain text to type', (
        tester,
      ) async {
        final controller = await closeCode(tester);
        await type(tester, ' z');

        controller.undo();
        await tester.pump();
        await type(tester, 'x');

        expect(controller.document.toDelta().toJson(), [
          code,
          {'insert': 'x\n'},
        ]);
      });
    });

    testWidgets('Undo of text typed as code goes on as code', (tester) async {
      final state = await startTyping(
        tester,
        content:
            '{"ops":[{"insert":"npm","attributes":{"code":true}},'
            '{"insert":"\\n"}]}',
      );
      final controller = state.controller
        ..updateSelection(
          const TextSelection.collapsed(offset: 3),
          ChangeSource.local,
        );
      await tester.pump();
      await type(tester, 'z');

      controller.undo();
      await tester.pump();
      await type(tester, 'x');

      expect(controller.document.toPlainText(), 'npmx\n');
      expect(controller.document.toDelta().toJson().first, {
        'insert': 'npmx',
        'attributes': {'code': true},
      });
    });

    List<Map<String, dynamic>> opsOf(RichTextEditorState state) => [
      for (final op in state.controller.document.toDelta().toList())
        op.toJson(),
    ];

    group('goes on in the styles the toolbar shows', () {
      const bold = {'bold': true};

      Future<void> backspace(WidgetTester tester) async {
        final editor = tester.state<RichTextEditorState>(
          find.byType(RichTextEditor),
        );
        final value = editor.controller.plainTextEditingValue;
        final start = value.selection.isCollapsed
            ? value.selection.start - 1
            : value.selection.start;
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: value.text.replaceRange(start, value.selection.end, ''),
            selection: TextSelection.collapsed(offset: start),
          ),
        );
        await tester.pump();
      }

      Future<RichTextEditorState> startInWord(
        WidgetTester tester, {
        Map<String, dynamic>? style,
        Map<String, dynamic>? line,
        int offset = 4,
      }) async {
        final state = await startTyping(
          tester,
          content: jsonEncode({
            'ops': [
              {'insert': 'word', 'attributes': ?style},
              {'insert': '\n', 'attributes': ?line},
              {'insert': 'next\n'},
            ],
          }),
        );
        state.controller.updateSelection(
          TextSelection.collapsed(offset: offset),
          ChangeSource.local,
        );
        await tester.pump();
        return state;
      }

      Future<void> switchBold(
        WidgetTester tester,
        RichTextEditorState state,
      ) async {
        state.controller.toggleInline(Attribute.bold);
        await tester.pump();
      }

      Future<Object?> typeLetter(
        WidgetTester tester,
        RichTextEditorState state,
      ) async {
        final isBold = state.controller.isOn(Attribute.bold);
        await type(tester, 'z');
        final style = [
          for (final op in opsOf(state))
            if ('${op['insert']}'.contains('z')) op['attributes'],
        ].single;
        expect(style, isBold ? bold : null, reason: 'as the toolbar shows');
        return style;
      }

      for (final (kind, line) in [
        ('a plain line', null),
        ('a heading', {'header': 2}),
        ('a bullet', {'list': 'bullet'}),
        ('an open item', {'list': 'unchecked'}),
        ('a checked item', {'list': 'checked'}),
        ('a quote', {'blockquote': true}),
      ]) {
        testWidgets('after bold is switched on or off right before Enter in '
            '$kind', (tester) async {
          var state = await startInWord(tester, line: line);
          await switchBold(tester, state);
          await type(tester, '\n');
          expect(await typeLetter(tester, state), bold);
          await tester.pumpWidget(const SizedBox());

          state = await startInWord(tester, style: bold, line: line);
          await switchBold(tester, state);
          await type(tester, '\n');
          expect(await typeLetter(tester, state), isNull);
        });
      }

      testWidgets('after Enter in an empty note', (tester) async {
        final state = await startTyping(tester);
        await switchBold(tester, state);

        await type(tester, '\n');

        expect(await typeLetter(tester, state), bold);
        expect(opsOf(state).last, {'insert': '\n'});
      });

      testWidgets('after Enter in the middle of bold text', (tester) async {
        final state = await startInWord(tester, style: bold, offset: 2);
        await switchBold(tester, state);

        await type(tester, '\n');

        expect(await typeLetter(tester, state), isNull);
      });

      testWidgets('after Enter at the start of a checked item', (tester) async {
        final state = await startInWord(
          tester,
          style: bold,
          line: {'list': 'checked'},
          offset: 0,
        );

        await type(tester, '\n');

        expect(state.controller.isOnEmptyLine, isTrue);
        expect(await typeLetter(tester, state), bold);
      });

      testWidgets('after a checked item above moves to the bottom', (
        tester,
      ) async {
        final state = await startTyping(
          tester,
          content: jsonEncode({
            'ops': [
              for (final (text, style) in [('one', null), ('two', bold)]) ...[
                {'insert': text, 'attributes': ?style},
                {
                  'insert': '\n',
                  'attributes': {'list': 'unchecked'},
                },
              ],
            ],
          }),
        );
        state.controller.updateSelection(
          const TextSelection.collapsed(offset: 7),
          ChangeSource.local,
        );
        await tester.tap(checkboxSlot(0));
        await tester.pump();

        await type(tester, '\n');
        await tester.pump(const Duration(seconds: 1));

        expect(state.getPlainText(), 'two\n\none');
        expect(await typeLetter(tester, state), bold);
      });

      testWidgets('after a second Enter that leaves a list', (tester) async {
        final state = await startInWord(
          tester,
          style: bold,
          line: {'list': 'bullet'},
        );
        await type(tester, '\n');
        await switchBold(tester, state);

        await type(tester, '\n');

        expect(state.controller.lineKind, LineKind.text);
        expect(await typeLetter(tester, state), isNull);
      });

      testWidgets('after a starter', (tester) async {
        final state = await startInWord(tester);
        await switchBold(tester, state);

        await type(tester, '\n- ');

        expect(state.controller.lineKind, LineKind.bullet);
        expect(await typeLetter(tester, state), bold);
      });

      testWidgets('after a deletion leaves the line empty', (tester) async {
        var state = await startInWord(tester, style: bold);
        await type(tester, '\nq');
        await backspace(tester);
        expect(await typeLetter(tester, state), bold);
        await tester.pumpWidget(const SizedBox());

        state = await startInWord(tester, style: bold);
        await switchBold(tester, state);
        await type(tester, '\nq');
        await backspace(tester);
        expect(await typeLetter(tester, state), isNull);
      });

      testWidgets('after Backspace', (tester) async {
        var state = await startInWord(tester);
        await switchBold(tester, state);
        await backspace(tester);
        expect(await typeLetter(tester, state), bold);
        await tester.pumpWidget(const SizedBox());

        state = await startInWord(tester, style: bold);
        await switchBold(tester, state);
        await backspace(tester);
        expect(await typeLetter(tester, state), isNull);
      });

      testWidgets('in an empty line below bold text, which has none', (
        tester,
      ) async {
        final state = await startInWord(tester, style: bold);
        await type(tester, '\n');
        for (final offset in [0, 5]) {
          state.controller.updateSelection(
            TextSelection.collapsed(offset: offset),
            ChangeSource.local,
          );
          await tester.pump();
        }

        expect(await typeLetter(tester, state), isNull);
      });

      testWidgets('after a keyboard rewrites a note of one line', (
        tester,
      ) async {
        final state = await startTyping(
          tester,
          content:
              '{"ops":[{"insert":"He go "},'
              '{"insert":"home","attributes":{"bold":true}},{"insert":"\\n"}]}',
        );
        final value = state.controller.plainTextEditingValue;
        for (final (text, selection) in [
          (value.text, const TextSelection(baseOffset: 0, extentOffset: 11)),
          ('He went home\n', const TextSelection.collapsed(offset: 12)),
        ]) {
          tester.testTextInput.updateEditingValue(
            TextEditingValue(text: text, selection: selection),
          );
          await tester.pump();
        }

        expect(await typeLetter(tester, state), bold);
      });
    });

    testWidgets('a starter and a space start a line of that kind', (
      tester,
    ) async {
      final state = await startTyping(tester);

      await type(tester, '- milk');

      expect(state.controller.lineKind, LineKind.bullet);
      expect(state.controller.document.toPlainText(), 'milk\n');

      await type(tester, '\n[x] eggs');
      expect(opsOf(state), [
        {'insert': 'milk'},
        {
          'insert': '\n',
          'attributes': {'list': 'bullet'},
        },
        {'insert': 'eggs'},
        {
          'insert': '\n',
          'attributes': {'list': 'checked'},
        },
      ]);
    });

    testWidgets('Undo right after a starter gives back what was typed', (
      tester,
    ) async {
      final state = await startTyping(tester);

      await type(tester, '1. ');
      expect(state.controller.lineKind, LineKind.numbered);

      state.controller.undo();
      await tester.pump();

      expect(state.controller.document.toPlainText(), '1. \n');
      expect(state.controller.lineKind, LineKind.text);
    });

    testWidgets('a starter in a code block stays text', (tester) async {
      final state = await startTyping(
        tester,
        content: '{"ops":[{"insert":"\\n","attributes":{"code-block":true}}]}',
      );

      await type(tester, '# ');

      expect(state.controller.document.toPlainText(), '# \n');
      expect(state.controller.lineKind, LineKind.code);
    });

    testWidgets('an address links once a space follows it, without the '
        'brackets and punctuation around it', (tester) async {
      final state = await startTyping(tester);

      await type(tester, 'see (www.example.com/a). ok');

      expect(opsOf(state), [
        {'insert': 'see ('},
        {
          'insert': 'www.example.com/a',
          'attributes': {'link': 'https://www.example.com/a'},
        },
        {'insert': '). ok\n'},
      ]);
    });

    testWidgets('an address with its scheme and an email link at a line '
        'break', (tester) async {
      final state = await startTyping(tester);

      await type(tester, 'https://example.com\nhi@example.com\n');

      expect(opsOf(state), [
        {
          'insert': 'https://example.com',
          'attributes': {'link': 'https://example.com'},
        },
        {'insert': '\n'},
        {
          'insert': 'hi@example.com',
          'attributes': {'link': 'mailto:hi@example.com'},
        },
        {'insert': '\n\n'},
      ]);
    });

    testWidgets('nothing links letter by letter or on a bare name', (
      tester,
    ) async {
      final state = await startTyping(tester);

      await type(tester, 'https://example.com');
      expect(state.getContent(), isNot(contains('link')));

      await type(tester, ' and example.com ');
      expect(opsOf(state), [
        {
          'insert': 'https://example.com',
          'attributes': {'link': 'https://example.com'},
        },
        {'insert': ' and example.com \n'},
      ]);
    });

    testWidgets('an address in bold keeps its bold', (tester) async {
      final state = await startTyping(
        tester,
        content:
            '{"ops":[{"insert":"www.example.com","attributes":{"bold":true}},'
            '{"insert":"\\n"}]}',
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 15),
        ChangeSource.local,
      );
      await tester.pump();

      await type(tester, ' ');

      expect(opsOf(state).first, {
        'insert': 'www.example.com',
        'attributes': {'bold': true, 'link': 'https://www.example.com'},
      });
    });

    testWidgets('an address in code or already linked stays as it is', (
      tester,
    ) async {
      final code = await startTyping(
        tester,
        content: '{"ops":[{"insert":"\\n","attributes":{"code-block":true}}]}',
      );
      await type(tester, 'www.example.com ');
      expect(code.getContent(), isNot(contains('link')));

      final linked = await startTyping(
        tester,
        content:
            '{"ops":[{"insert":"www.example.com",'
            '"attributes":{"link":"https://other.example"}},'
            '{"insert":"\\n"}]}',
      );
      linked.controller.updateSelection(
        const TextSelection.collapsed(offset: 15),
        ChangeSource.local,
      );
      await tester.pump();
      await type(tester, ' ');
      expect(linked.getContent(), contains('https://other.example'));
      expect(linked.getContent(), isNot(contains('https://www.')));
    });

    testWidgets('Undo right after a link takes off only the link', (
      tester,
    ) async {
      final state = await startTyping(tester);

      await type(tester, 'www.example.com ');
      expect(state.getContent(), contains('link'));

      state.controller.undo();
      await tester.pump();

      expect(state.controller.document.toPlainText(), 'www.example.com \n');
      expect(state.getContent(), isNot(contains('link')));

      await type(tester, 'x');
      expect(state.getContent(), isNot(contains('link')));
    });

    testWidgets('links nothing that the app itself puts in', (tester) async {
      final (state, _) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"www.example.com\\n"}]}',
      );

      state.applyLineKind(LineKind.checklist);
      await tester.pump();

      expect(state.getContent(), isNot(contains('link')));
    });

    /// What Gboard's proofreading sends: the whole text selected up to the
    /// very end, then the corrected text in its place, caret at its end.
    Future<void> rewriteAll(WidgetTester tester, String text) async {
      final editor = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );
      final value = editor.controller.plainTextEditingValue;
      tester.testTextInput.updateEditingValue(
        value.copyWith(
          selection: TextSelection(
            baseOffset: 0,
            extentOffset: value.text.length,
          ),
        ),
      );
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        ),
      );
      await tester.pump();
    }

    testWidgets('a keyboard that rewrites the whole note keeps its last line '
        'break', (tester) async {
      final state = await startTyping(
        tester,
        content: '{"ops":[{"insert":"He go home.\\n"}]}',
      );

      await rewriteAll(tester, 'He went home.');

      expect(state.controller.document.toPlainText(), 'He went home.\n');
      expect(state.selection, const TextSelection.collapsed(offset: 13));
      expect(
        tester.testTextInput.editingState?['text'],
        'He went home.\n',
        reason: 'the keyboard is told the line break is still there',
      );

      await rewriteAll(tester, 'He went home now.\n');

      expect(state.controller.document.toPlainText(), 'He went home now.\n');
    });

    testWidgets('a keyboard that rewrites the whole note changes only the '
        'words it corrects', (tester) async {
      List<Map<String, dynamic>> note(String verb) => [
        {'insert': 'He $verb to the '},
        {
          'insert': 'park',
          'attributes': {'bold': true},
        },
        {'insert': '. She $verb home.\nMilk'},
        {
          'insert': '\n',
          'attributes': {'list': 'checked'},
        },
      ];
      final state = await startTyping(
        tester,
        content: jsonEncode({'ops': note('go')}),
      );

      await rewriteAll(tester, 'He went to the park. She went home.\nMilk');

      expect(opsOf(state), note('went'));
      expect(state.selection, const TextSelection.collapsed(offset: 40));

      state.controller.undo();
      await tester.pump();

      expect(opsOf(state), note('go'), reason: 'one Undo takes it all back');
    });

    testWidgets('Enter that corrects the last word of a heading starts a plain '
        'line, and one Undo takes both back', (tester) async {
      List<Map<String, dynamic>> note(String word, [String typed = '']) => [
        {'insert': 'To $word'},
        {
          'insert': '\n',
          'attributes': {'header': 2},
        },
        {'insert': '${typed}Milk\n'},
      ];
      final state = await startTyping(
        tester,
        content: jsonEncode({'ops': note('recieve')}),
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 10),
        ChangeSource.local,
      );
      await tester.pump();

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'To receive\n\nMilk\n',
          selection: TextSelection.collapsed(offset: 11),
        ),
      );
      await tester.pump();

      expect(opsOf(state), note('receive', '\n'));
      expect(state.selection, const TextSelection.collapsed(offset: 11));

      state.controller.undo();
      await tester.pump();

      expect(opsOf(state), note('recieve'));
    });

    testWidgets('the keyboard gets nothing back for what it corrects', (
      tester,
    ) async {
      for (final (before, after) in [
        ('see teh', 'see the '),
        ('to recieve', 'to receive '),
        ('I form', 'I from '),
        ('He go to the park and go home', 'He went to the park and went home'),
      ]) {
        final state = await startTyping(
          tester,
          content: '{"ops":[{"insert":"$before\\n"}]}',
        );
        state.controller.updateSelection(
          TextSelection.collapsed(offset: before.length),
          ChangeSource.local,
        );
        await tester.pump();
        tester.testTextInput.log.clear();

        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: '$after\n',
            selection: TextSelection.collapsed(offset: after.length),
          ),
        );
        await tester.pump();

        expect(state.controller.document.toPlainText(), '$after\n');
        expect(
          tester.testTextInput.log.map((call) => call.method),
          isNot(contains('TextInput.setEditingState')),
          reason: after,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('other text the keyboard puts over selected words takes none '
        'of their formatting', (tester) async {
      final state = await startTyping(
        tester,
        content:
            '{"ops":[{"insert":"Read the last "},{"insert":"chapter",'
            '"attributes":{"link":"https://example.com"}},{"insert":"\\n"}]}',
      );
      state.controller.updateSelection(
        const TextSelection(baseOffset: 0, extentOffset: 21),
        ChangeSource.local,
      );
      await tester.pump();

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Send the last letter to the bank\n',
          selection: TextSelection.collapsed(offset: 32),
        ),
      );
      await tester.pump();

      expect(opsOf(state), [
        {'insert': 'Send the last letter to the bank\n'},
      ]);
    });

    testWidgets('a text shortcut for an address gives the address, and a '
        'space links it', (tester) async {
      final state = await startTyping(
        tester,
        content: '{"ops":[{"insert":"msite\\n"}]}',
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        ChangeSource.local,
      );
      await tester.pump();

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'https://example.com \n',
          selection: TextSelection.collapsed(offset: 20),
        ),
      );
      await tester.pump();

      expect(opsOf(state), [
        {
          'insert': 'https://example.com',
          'attributes': {'link': 'https://example.com'},
        },
        {'insert': ' \n'},
      ]);
    });

    testWidgets('a keyboard that sends the whole note back unchanged leaves '
        'its formatting and caret', (tester) async {
      final state = await startTyping(
        tester,
        content:
            '{"ops":[{"insert":"Pack the "},'
            '{"insert":"blue","attributes":{"bold":true}},'
            '{"insert":" umbrella\\n"}]}',
      );
      final before = opsOf(state);

      tester.testTextInput.updateEditingValue(
        const TextEditingValue(
          text: 'Pack the blue umbrella',
          selection: TextSelection.collapsed(offset: 4),
        ),
      );
      await tester.pump();

      expect(opsOf(state), before);
      expect(state.selection, const TextSelection.collapsed(offset: 4));
    });

    testWidgets('a paste over selected words goes in the way Quill puts it '
        'in', (tester) async {
      const content =
          '{"ops":[{"insert":"Pack the "},'
          '{"insert":"blue","attributes":{"bold":true}},'
          '{"insert":" umbrella\\n"}]}';
      final state = await startTyping(tester, content: content);
      final quill = QuillController(
        document: Document.fromJson(
          (jsonDecode(content) as Map<String, dynamic>)['ops'] as List,
        ),
        selection: const TextSelection.collapsed(offset: 0),
      );
      addTearDown(quill.dispose);

      for (final controller in [state.controller, quill]) {
        controller.replaceText(
          5,
          8,
          'the red',
          const TextSelection.collapsed(offset: 12),
        );
      }
      await tester.pump();

      expect(state.controller.document.toDelta(), quill.document.toDelta());
    });
  });

  group('the first line', () {
    testWidgets('addFirstLine puts words on an empty first line of text, '
        'with the caret at its start', (tester) async {
      final (state, focusNode) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"\\nmore\\n"}]}',
      );

      state.addFirstLine('plan');
      await tester.pump();

      expect(focusNode.hasFocus, isTrue);
      expect(state.controller.document.toPlainText(), 'plan\nmore\n');
      expect(state.selection, const TextSelection.collapsed(offset: 0));
    });

    testWidgets('addFirstLine adds a line of plain text above a heading or '
        'a list', (tester) async {
      for (final line in ['{"header":1}', '{"list":"bullet"}']) {
        final (state, _) = await pumpEditor(
          tester,
          content:
              '{"ops":[{"insert":"Plan"},'
              '{"insert":"\\n","attributes":$line}]}',
        );
        state.controller.updateSelection(
          const TextSelection.collapsed(offset: 4),
          ChangeSource.local,
        );

        state.addFirstLine('later');
        await tester.pump();

        expect(state.controller.document.toPlainText(), 'later\nPlan\n');
        expect(state.selection, const TextSelection.collapsed(offset: 0));
        expect(state.controller.lineKind, LineKind.text, reason: line);
        expect(
          state.controller.document.toDelta().last.attributes,
          jsonDecode(line),
          reason: line,
        );
      }
    });

    testWidgets('addFirstLine with no words adds an empty line on top', (
      tester,
    ) async {
      final (state, _) = await pumpEditor(tester);

      state.addFirstLine('');
      await tester.pump();

      expect(state.controller.document.toPlainText(), '\nhi\n');
      expect(state.selection, const TextSelection.collapsed(offset: 0));

      state.controller.undo();
      await tester.pump();
      expect(state.controller.document.toPlainText(), 'hi\n');
    });

    testWidgets('startLineAtTop puts the caret on the new line wherever it '
        'was', (tester) async {
      final (state, _) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"one\\ntwo\\n"}]}',
      );
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 6),
        ChangeSource.local,
      );

      state.startLineAtTop(LineKind.checklist);
      await tester.pump();

      expect(state.controller.document.toPlainText(), '\none\ntwo\n');
      expect(state.selection, const TextSelection.collapsed(offset: 0));
      expect(state.controller.lineKind, LineKind.checklist);
      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        ChangeSource.local,
      );
      expect(state.controller.lineKind, LineKind.text);
    });

    group('Backspace at its start', () {
      Future<(RichTextEditorState, List<String>)> pressBackspace(
        WidgetTester tester,
        String content, {
        int caret = 0,
      }) async {
        final joined = <String>[];
        final (state, focusNode) = await pumpEditor(
          tester,
          content: content,
          onBackspaceAtStart: joined.add,
        );
        focusNode.requestFocus();
        await tester.pump();
        state.controller.updateSelection(
          TextSelection.collapsed(offset: caret),
          ChangeSource.local,
        );
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        return (state, joined);
      }

      testWidgets('hands over a line of plain text and takes it out', (
        tester,
      ) async {
        final (state, joined) = await pressBackspace(
          tester,
          '{"ops":[{"insert":"plan "},{"insert":"b","attributes":{"bold":true}},'
          '{"insert":"\\nmore\\n"}]}',
        );

        expect(joined, ['plan b']);
        expect(state.controller.document.toPlainText(), 'more\n');
      });

      testWidgets('keeps one empty line when that was the only one', (
        tester,
      ) async {
        final (state, joined) = await pressBackspace(
          tester,
          '{"ops":[{"insert":"plan\\n"}]}',
        );

        expect(joined, ['plan']);
        expect(state.controller.document.toPlainText(), '\n');
      });

      testWidgets('takes the style off a styled first line before handing '
          'it over', (tester) async {
        for (final style in [
          '{"list":"bullet"}',
          '{"list":"unchecked"}',
          '{"header":1}',
          '{"blockquote":true}',
          '{"code-block":true}',
        ]) {
          final (state, joined) = await pressBackspace(
            tester,
            '{"ops":[{"insert":"milk"},'
            '{"insert":"\\n","attributes":$style},{"insert":"more\\n"}]}',
          );

          expect(joined, isEmpty, reason: style);
          expect(state.controller.document.toDelta().toJson(), [
            {'insert': 'milk\nmore\n'},
          ], reason: style);

          await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
          await tester.pump();
          expect(joined, ['milk'], reason: style);
        }
      });

      testWidgets('leaves the middle of a line to the usual Backspace', (
        tester,
      ) async {
        final (state, joined) = await pressBackspace(
          tester,
          '{"ops":[{"insert":"plan\\n"}]}',
          caret: 2,
        );

        expect(joined, isEmpty);
        expect(state.controller.document.toPlainText(), 'pan\n');
      });
    });
  });

  testWidgets('a tap in the margin below the words or beside folded checked '
      'items goes where a tap below the note goes', (tester) async {
    final folds = <bool>[];
    final (state, _) = await pumpEditor(
      tester,
      content:
          '{"ops":[{"insert":"Eggs"},{"insert":"\\n","attributes":{"list":"unchecked"}},'
          '{"insert":"Milk"},{"insert":"\\n","attributes":{"list":"checked"}},'
          '{"insert":"Bread"},{"insert":"\\n","attributes":{"list":"checked"}}]}',
      isCheckedFolded: true,
      onCheckedFoldChanged: folds.add,
    );
    final editor = tester.allRenderObjects.whereType<RenderEditor>().first;

    for (final y in [editor.size.height + 10, editor.size.height - 1]) {
      state.tapBeside(editor.localToGlobal(Offset(-1, y)));
      await tester.pumpAndSettle();

      expect(state.selection, const TextSelection.collapsed(offset: 4));
      expect(folds, isEmpty, reason: 'the checked items stay folded');
    }
  });

  group('dragging after a long-press', () {
    const words = 'The Quick Brown Fox Jumps';

    Offset charAt(WidgetTester tester, int offset) {
      final editor = tester.allRenderObjects.whereType<RenderEditor>().first;
      final left = editor.getLocalRectForCaret(TextPosition(offset: offset));
      final right = editor.getLocalRectForCaret(
        TextPosition(offset: offset + 1),
      );
      return editor.localToGlobal(
        Offset((left.left + right.left) / 2, left.center.dy),
      );
    }

    Future<String> dragFromFox(
      WidgetTester tester,
      Offset Function() to,
    ) async {
      final (state, focusNode) = await pumpEditor(
        tester,
        content: jsonEncode({
          'ops': [
            {'insert': '$words\n'},
          ],
        }),
      );
      focusNode.requestFocus();
      await tester.pump();
      final gesture = await tester.startGesture(
        charAt(tester, words.indexOf('Fox') + 1),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      expect(state.textIn(state.selection), 'Fox');
      await gesture.moveTo(to());
      await tester.pump();
      final selected = state.textIn(state.selection);
      await gesture.up();
      await tester.pump();
      return selected;
    }

    testWidgets('to the left keeps the pressed word and takes in the one '
        'under the finger', (tester) async {
      expect(
        await dragFromFox(
          tester,
          () => charAt(tester, words.indexOf('Brown') + 2),
        ),
        'Brown Fox',
      );
    });

    testWidgets('past the start of the line takes in its first word', (
      tester,
    ) async {
      expect(
        await dragFromFox(
          tester,
          () => charAt(tester, 0) - const Offset(40, 0),
        ),
        'The Quick Brown Fox',
      );
    });

    testWidgets('to the right still selects whole words', (tester) async {
      expect(
        await dragFromFox(
          tester,
          () => charAt(tester, words.indexOf('Jumps') + 1),
        ),
        'Fox Jumps',
      );
    });
  });

  group('a long-press on iOS', () {
    const iOS = TargetPlatformVariant({TargetPlatform.iOS});
    const words = 'The Quick Brown Fox Jumps';

    Offset charAt(WidgetTester tester, int offset) {
      final editor = tester.allRenderObjects.whereType<RenderEditor>().first;
      final left = editor.getLocalRectForCaret(TextPosition(offset: offset));
      final right = editor.getLocalRectForCaret(
        TextPosition(offset: offset + 1),
      );
      return editor.localToGlobal(
        Offset((left.left + right.left) / 2, left.center.dy),
      );
    }

    /// Presses "Fox", then drags to "Jumps"; returns what each selected.
    Future<(String, String)> pressFox(
      WidgetTester tester, {
      bool canEdit = true,
      bool isEditing = false,
    }) async {
      final (state, focusNode) = await pumpEditor(
        tester,
        canEdit: canEdit,
        content: jsonEncode({
          'ops': [
            {'insert': '$words\n'},
          ],
        }),
      );
      if (isEditing) {
        focusNode.requestFocus();
        await tester.pump();
      }
      final gesture = await tester.startGesture(
        charAt(tester, words.indexOf('Fox') + 1),
      );
      await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
      final pressed = state.textIn(state.selection);
      await gesture.moveTo(charAt(tester, words.indexOf('Jumps') + 1));
      await tester.pump();
      final dragged = state.textIn(state.selection);
      await gesture.up();
      await tester.pump();
      return (pressed, dragged);
    }

    testWidgets(
      'on a note not being edited selects the word, then whole words',
      (tester) async {
        expect(await pressFox(tester), ('Fox', 'Fox Jumps'));
      },
      variant: iOS,
    );

    testWidgets(
      'on a note you can only view selects the word, then whole words',
      (tester) async {
        expect(await pressFox(tester, canEdit: false), ('Fox', 'Fox Jumps'));
      },
      variant: iOS,
    );

    testWidgets('in a note being edited moves the caret with the finger', (
      tester,
    ) async {
      expect(await pressFox(tester, isEditing: true), ('', ''));
    }, variant: iOS);
  });

  group('Backspace at the start of a later line', () {
    const bullet = {'list': 'bullet'};

    Future<RichTextEditorState> pumpWithCaretAt(
      WidgetTester tester,
      List<(String, Map<String, dynamic>?)> lines,
      int caret,
    ) async {
      final (state, focusNode) = await pumpEditor(
        tester,
        content: jsonEncode({
          'ops': [
            for (final (text, attributes) in lines) ...[
              {'insert': text},
              {'insert': '\n', 'attributes': ?attributes},
            ],
          ],
        }),
      );
      focusNode.requestFocus();
      await tester.pump();
      state.controller.updateSelection(
        TextSelection.collapsed(offset: caret),
        ChangeSource.local,
      );
      await tester.pump();
      return state;
    }

    Future<void> backspace(
      WidgetTester tester, {
      bool selectsFirst = false,
    }) async {
      final state = tester.state<RichTextEditorState>(
        find.byType(RichTextEditor),
      );
      final value = state.controller.plainTextEditingValue;
      final at = value.selection.start;
      if (selectsFirst) {
        tester.testTextInput.updateEditingValue(
          value.copyWith(
            selection: TextSelection(baseOffset: at - 1, extentOffset: at),
          ),
        );
        await tester.pump();
      }
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: value.text.replaceRange(at - 1, at, ''),
          selection: TextSelection.collapsed(offset: at - 1),
        ),
      );
      await tester.pump();
    }

    List<(String, Object?, Object?)> linesOf(RichTextEditorState state) {
      final document = state.controller.document;
      final text = document.toPlainText();
      return [
        for (final line in parseDocumentLines(document))
          (
            text.substring(
              line.startOffset,
              line.startOffset + line.length - 1,
            ),
            line.newlineAttributes?['list'],
            line.newlineAttributes?['indent'],
          ),
      ];
    }

    testWidgets('takes the bullet off first, then joins the line to the one '
        'above', (tester) async {
      final state = await pumpWithCaretAt(tester, [
        ('Milk', bullet),
        ('Bread', bullet),
      ], 5);

      await backspace(tester);
      expect(linesOf(state), [('Milk', 'bullet', null), ('Bread', null, null)]);
      expect(state.selection, const TextSelection.collapsed(offset: 5));
      expect(
        tester.testTextInput.editingState?['text'],
        state.controller.plainTextEditingValue.text,
        reason: 'the keyboard is told the line break is still there',
      );

      await backspace(tester);
      expect(linesOf(state), [('MilkBread', 'bullet', null)]);
    });

    testWidgets('moves an indented item out a level at a time, as the web '
        'does', (tester) async {
      final state = await pumpWithCaretAt(tester, [
        ('Trip', {'list': 'unchecked'}),
        ('Tickets', {'list': 'unchecked'}),
        ('Seats', {'list': 'checked', 'indent': 2}),
      ], 13);

      await backspace(tester);
      expect(linesOf(state).last, ('Seats', 'checked', 1));
      await backspace(tester);
      expect(linesOf(state).last, ('Seats', 'checked', null));
      await backspace(tester);
      expect(linesOf(state).last, ('Seats', null, null));
      await backspace(tester);
      expect(linesOf(state).last, ('TicketsSeats', 'unchecked', null));
    });

    testWidgets('joins lines inside a code block, and takes the code off its '
        'first line', (tester) async {
      const code = {'code-block': true};
      final state = await pumpWithCaretAt(tester, [
        ('note', null),
        ('a = 1', code),
        ('b = 2', code),
      ], 11);

      await backspace(tester);
      expect(state.controller.document.toPlainText(), 'note\na = 1b = 2\n');

      state.controller.updateSelection(
        const TextSelection.collapsed(offset: 5),
        ChangeSource.local,
      );
      await tester.pump();
      await backspace(tester);
      expect(state.controller.document.toDelta().toJson().first, {
        'insert': 'note\na = 1b = 2\n',
      });
    });

    testWidgets('the iPhone keyboard, which selects the line break before '
        'taking it out, does the same', (tester) async {
      final state = await pumpWithCaretAt(tester, [
        ('Milk', bullet),
        ('Bread', bullet),
      ], 5);

      await backspace(tester, selectsFirst: true);
      expect(linesOf(state), [('Milk', 'bullet', null), ('Bread', null, null)]);
      expect(state.selection, const TextSelection.collapsed(offset: 5));

      await backspace(tester, selectsFirst: true);
      expect(linesOf(state), [('MilkBread', 'bullet', null)]);
    });

    testWidgets('a hardware keyboard\'s Backspace does the same', (
      tester,
    ) async {
      final state = await pumpWithCaretAt(tester, [
        ('Milk', bullet),
        ('Bread', bullet),
      ], 5);

      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();

      expect(linesOf(state), [('Milk', 'bullet', null), ('Bread', null, null)]);
    });

    group('under a blank first line', () {
      final presses = <String, Future<void> Function(WidgetTester)>{
        'a deleted line break': backspace,
        'a line break selected first': (tester) =>
            backspace(tester, selectsFirst: true),
        'a key press': (tester) async {
          await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
          await tester.pump();
        },
      };
      for (final MapEntry(key: name, value: press) in presses.entries) {
        testWidgets('takes the blank line out and keeps the bullet, sent as '
            '$name', (tester) async {
          final state = await pumpWithCaretAt(tester, [
            ('', null),
            ('Milk', bullet),
            ('Bread', bullet),
          ], 1);

          await press(tester);
          expect(linesOf(state), [
            ('Milk', 'bullet', null),
            ('Bread', 'bullet', null),
          ]);
          expect(state.selection, const TextSelection.collapsed(offset: 0));

          state.controller.undo();
          await tester.pump();
          expect(linesOf(state), [
            ('', null, null),
            ('Milk', 'bullet', null),
            ('Bread', 'bullet', null),
          ]);
        });
      }

      testWidgets('keeps a checked item, its level, a heading, a quote and '
          'code', (tester) async {
        for (final attributes in <Map<String, dynamic>>[
          {'list': 'checked', 'indent': 1},
          {'header': 2},
          {'blockquote': true},
          {'code-block': true},
        ]) {
          final state = await pumpWithCaretAt(tester, [
            ('', null),
            ('Milk', attributes),
          ], 1);

          await backspace(tester);
          expect(state.controller.document.toDelta().toJson(), [
            {'insert': 'Milk'},
            {'insert': '\n', 'attributes': attributes},
          ]);
          await tester.pumpWidget(const SizedBox());
        }
      });

      testWidgets('takes the bullet off first under a blank bullet or a '
          'later blank line', (tester) async {
        var state = await pumpWithCaretAt(tester, [
          ('', bullet),
          ('Milk', bullet),
        ], 1);
        await backspace(tester);
        expect(linesOf(state), [('', 'bullet', null), ('Milk', null, null)]);
        await tester.pumpWidget(const SizedBox());

        state = await pumpWithCaretAt(tester, [
          ('Shop', null),
          ('', null),
          ('Milk', bullet),
        ], 6);
        await backspace(tester);
        expect(linesOf(state), [
          ('Shop', null, null),
          ('', null, null),
          ('Milk', null, null),
        ]);
      });
    });

    testWidgets('one Undo gives the bullet back', (tester) async {
      final state = await pumpWithCaretAt(tester, [
        ('Milk', bullet),
        ('Bread', bullet),
      ], 5);

      await backspace(tester);
      state.controller.undo();
      await tester.pump();

      expect(linesOf(state), [
        ('Milk', 'bullet', null),
        ('Bread', 'bullet', null),
      ]);
    });
  });

  group('words on an empty note', () {
    String? placeholder(WidgetTester tester) =>
        tester.widget<QuillEditor>(find.byType(QuillEditor)).config.placeholder;

    Finder slashHint() => find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is SlashHint,
    );

    testWidgets('"Start writing" shows only while the empty text waits', (
      tester,
    ) async {
      final (state, focusNode) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"\\n"}]}',
      );
      expect(placeholder(tester), 'Start writing');

      focusNode.requestFocus();
      await tester.pump();
      await tester.pump();
      expect(placeholder(tester), isNull);

      focusNode.unfocus();
      await tester.pump();
      await tester.pump();
      expect(placeholder(tester), 'Start writing');

      state.applyLineKind(LineKind.checklist);
      await tester.pump();
      focusNode.unfocus();
      await tester.pump();
      await tester.pump();
      expect(placeholder(tester), isNull);
    });

    testWidgets('a note you can only view has no "Start writing"', (
      tester,
    ) async {
      await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"\\n"}]}',
        canEdit: false,
      );

      expect(placeholder(tester), isNull);
    });

    testWidgets('"Type / for more" shows on the empty line of plain text the '
        'caret is on', (tester) async {
      final (state, focusNode) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"\\n"}]}',
        hasSlashHint: true,
      );
      final hint = tester.renderObject(slashHint());
      expect(hint, paintsNothing);

      focusNode.requestFocus();
      await tester.pump();
      expect(hint, paints..paragraph(offset: Offset.zero));

      state.controller.replaceText(
        0,
        0,
        'a',
        const TextSelection.collapsed(offset: 1),
      );
      await tester.pump();
      expect(hint, paintsNothing);

      state.controller.replaceText(
        1,
        0,
        '\n',
        const TextSelection.collapsed(offset: 2),
      );
      await tester.pump();
      expect(hint, paints..paragraph());

      state.applyLineKind(LineKind.checklist);
      await tester.pump();
      expect(hint, paintsNothing);
    });

    testWidgets('only a note opened as new has "Type / for more"', (
      tester,
    ) async {
      final (_, focusNode) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"\\n"}]}',
      );
      focusNode.requestFocus();
      await tester.pump();

      expect(slashHint(), findsNothing);
    });

    testWidgets('onBlankChanged follows whether the note holds anything', (
      tester,
    ) async {
      final blank = <bool>[];
      final (state, _) = await pumpEditor(
        tester,
        content: '{"ops":[{"insert":"\\n"}]}',
        onBlankChanged: blank.add,
      );

      state.controller.replaceText(0, 0, '  \n', null);
      await tester.pump();
      expect(blank, isEmpty);

      state.controller.replaceText(0, 0, 'a', null);
      await tester.pump();
      state.controller.replaceText(0, 1, '', null);
      await tester.pump();
      expect(blank, [false, true]);

      state.applyLineKind(LineKind.checklist);
      await tester.pump();
      expect(blank, [false, true, false]);
      expect(state.isBlank, isFalse);
    });
  });

  testWidgets('content round-trips through getContent', (tester) async {
    final (state, _) = await pumpEditor(tester);
    final decoded = jsonDecode(state.getContent()) as Map<String, dynamic>;
    expect(decoded['ops'], [
      {'insert': 'hi\n'},
    ]);
  });
}
