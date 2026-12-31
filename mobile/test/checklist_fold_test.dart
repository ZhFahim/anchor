import 'dart:convert';

import 'package:anchor/app/app_bootstrap.dart';
import 'package:anchor/core/storage/preferences_repository.dart';
import 'package:anchor/core/theme/anchor_density.dart';
import 'package:anchor/core/theme/note_typography.dart';
import 'package:anchor/core/theme/tokens/anchor_tokens.dart';
import 'package:anchor/features/notes/presentation/checked_folds_controller.dart';
import 'package:anchor/features/notes/presentation/editor/checklist_fold.dart';
import 'package:anchor/features/notes/presentation/editor/document_lines.dart';
import 'package:anchor/features/notes/presentation/editor/editor_palette.dart';
import 'package:anchor/features/notes/presentation/editor/line_kind.dart';
import 'package:anchor/features/notes/presentation/editor/list_markers.dart';
import 'package:anchor/features/notes/presentation/editor/rich_text_editor.dart';
import 'package:anchor/features/notes/presentation/editor/text_handle.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _plain = AnchorColors.light.notes['none']!;

final typography = NoteTypography(
  lineHeight: AnchorDensity.standard.noteLineHeight,
);

final palette = EditorPalette(
  muted: _plain.muted,
  surface: _plain.surface,
  border: _plain.border,
  background: _plain.bg,
  highlightFill: (name) => AnchorColors.light.highlights[name]!.fill,
  highlightInk: (name) => AnchorColors.light.highlights[name]!.ink!,
);

/// Items as "[ ]Milk" and, a level deeper, "  [x]Eggs"; other text is a
/// paragraph.
List<(String, String?, int)> linesOf(List<String> rows) => [
  for (final row in rows)
    if (RegExp(r'^( *)\[(.)\](.*)$').firstMatch(row) case final item?)
      (item[3]!, item[2] == 'x' ? 'checked' : 'unchecked', item[1]!.length ~/ 2)
    else
      (row, null, 0),
];

/// Lines of (text, list, indent); a null list is a paragraph.
String note(List<(String, String?, int)> lines) => jsonEncode({
  'ops': [
    for (final (text, list, indent) in lines) ...[
      if (text.isNotEmpty) {'insert': text},
      {
        'insert': '\n',
        if (list != null)
          'attributes': {'list': list, if (indent > 0) 'indent': indent},
      },
    ],
  ],
});

class _Host extends StatefulWidget {
  const _Host({
    required this.content,
    required this.sort,
    required this.folded,
    required this.canEdit,
    required this.focus,
    required this.onFold,
  });

  final String content;
  final bool sort;
  final bool folded;
  final bool canEdit;
  final FocusNode focus;
  final ValueChanged<bool> onFold;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final _scroll = ScrollController();
  late bool _folded = widget.folded;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    controller: _scroll,
    child: RichTextEditor(
      initialContent: widget.content,
      focusNode: widget.focus,
      canEdit: widget.canEdit,
      scrollController: _scroll,
      palette: palette,
      sortChecklistItems: widget.sort,
      isCheckedFolded: _folded,
      onCheckedFoldChanged: (folded) {
        widget.onFold(folded);
        setState(() => _folded = folded);
      },
    ),
  );
}

void main() {
  final folds = <bool>[];
  late FocusNode focus;

  Future<RichTextEditorState> pumpNote(
    WidgetTester tester,
    List<(String, String?, int)> lines, {
    bool sort = true,
    bool folded = false,
    bool canEdit = true,
  }) async {
    folds.clear();
    focus = FocusNode();
    addTearDown(focus.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates:
            FlutterQuillLocalizations.localizationsDelegates,
        home: Scaffold(
          body: _Host(
            content: note(lines),
            sort: sort,
            folded: folded,
            canEdit: canEdit,
            focus: focus,
            onFold: folds.add,
          ),
        ),
      ),
    );
    await tester.pump();
    return tester.state<RichTextEditorState>(find.byType(RichTextEditor));
  }

  Rect textOf(WidgetTester tester, String words) => tester.getRect(
    find.descendant(
      of: find.byType(QuillEditor),
      matching: find.text(words, findRichText: true),
    ),
  );

  Finder checkboxOf(String words) => find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == words,
  );

  const groceries = [
    ('Oat milk', 'unchecked', 0),
    ('Coffee beans', 'unchecked', 0),
    ('Eggs', 'checked', 0),
    ('Butter', 'checked', 0),
    ('After the list', null, 0),
  ];

  testWidgets('list lines keep one rhythm across indents, ticks and kinds', (
    tester,
  ) async {
    await pumpNote(tester, const [
      ('One', 'unchecked', 0),
      ('Two', 'unchecked', 1),
      ('Three', 'checked', 1),
      ('Four', 'unchecked', 0),
      ('Five', 'bullet', 0),
      ('Six', 'bullet', 1),
      ('Seven', 'ordered', 0),
      ('After', null, 0),
    ], sort: false);

    final tops = [
      for (final words in ['One', 'Two', 'Three', 'Four'])
        textOf(tester, words).top,
    ];
    final step = tops[1] - tops[0];
    for (var i = 2; i < tops.length; i++) {
      expect(tops[i] - tops[i - 1], moreOrLessEquals(step, epsilon: 0.01));
    }
    expect(
      textOf(tester, 'Five').top - tops.last,
      moreOrLessEquals(step + typography.listEndGap, epsilon: 0.01),
    );
    expect(
      textOf(tester, 'Six').top - textOf(tester, 'Five').top,
      moreOrLessEquals(step, epsilon: 0.01),
    );
    expect(
      textOf(tester, 'After').top - textOf(tester, 'Seven').top,
      moreOrLessEquals(
        step - typography.listLinePadding + typography.listEndGap,
        epsilon: 0.01,
      ),
    );
  });

  testWidgets('the checked items at the bottom sit under a row that counts '
      'them', (tester) async {
    await pumpNote(tester, groceries);

    expect(find.text('2 checked items'), findsOneWidget);
    final row = tester.getRect(find.byType(CheckedFoldRow));
    expect(
      row.height,
      moreOrLessEquals(AnchorTokens.sizeControlMedium, epsilon: 0.01),
    );
    final coffee = textOf(tester, 'Coffee beans');
    final eggs = textOf(tester, 'Eggs');
    final butter = textOf(tester, 'Butter');
    expect(
      eggs.top - coffee.top - AnchorTokens.sizeControlMedium,
      moreOrLessEquals(butter.top - eggs.top, epsilon: 0.01),
    );
    expect(row.top, greaterThan(coffee.bottom));
    expect(row.bottom, lessThan(eggs.top));
  });

  testWidgets('one checked item says so in the singular', (tester) async {
    await pumpNote(tester, const [
      ('Oat milk', 'unchecked', 0),
      ('Eggs', 'checked', 0),
    ]);
    expect(find.text('1 checked item'), findsOneWidget);
  });

  testWidgets('a checked item with an open one after it has no row', (
    tester,
  ) async {
    await pumpNote(tester, const [
      ('Pack', 'checked', 0),
      ('Chargers', 'unchecked', 1),
    ]);
    expect(find.byType(CheckedFoldRow), findsNothing);
  });

  testWidgets('with Move checked items to the bottom off there is no row', (
    tester,
  ) async {
    await pumpNote(tester, groceries, sort: false);
    expect(find.byType(CheckedFoldRow), findsNothing);
  });

  testWidgets('tapping the row folds the checked items away and remembers', (
    tester,
  ) async {
    final state = await pumpNote(tester, groceries);
    final rowBefore = tester.getRect(find.byType(CheckedFoldRow));
    final afterBefore = textOf(tester, 'After the list');
    final selectionBefore = state.controller.selection;

    await tester.tap(find.byType(CheckedFoldRow));
    await tester.pump();

    expect(folds, [true]);
    final row = tester.getRect(find.byType(CheckedFoldRow));
    expect(row.top, moreOrLessEquals(rowBefore.top, epsilon: 0.01));
    final after = textOf(tester, 'After the list');
    expect(
      after.top,
      moreOrLessEquals(row.bottom + typography.listEndGap, epsilon: 0.5),
    );
    expect(checkboxOf('Eggs'), findsNothing);
    expect(state.getContent(), contains('"list":"checked"'));
    expect(state.getPlainText(), contains('Butter'));
    expect(focus.hasFocus, isFalse);
    expect(state.controller.selection, selectionBefore);

    await tester.tap(find.byType(CheckedFoldRow));
    await tester.pump();
    expect(folds, [true, false]);
    expect(
      textOf(tester, 'After the list').top,
      moreOrLessEquals(afterBefore.top, epsilon: 0.01),
    );
    expect(checkboxOf('Eggs'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the row folds along the whole width of the text', (
    tester,
  ) async {
    final state = await pumpNote(tester, groceries);
    final row = tester.getRect(find.byType(CheckedFoldRow));
    final text = tester.getRect(find.byType(QuillEditor));
    final selectionBefore = state.controller.selection;
    expect(row.width, moreOrLessEquals(text.width, epsilon: 0.01));

    await tester.tapAt(Offset(row.right - 8, row.center.dy));
    await tester.pump();

    expect(folds, [true]);
    expect(checkboxOf('Eggs'), findsNothing);
    expect(focus.hasFocus, isFalse);
    expect(state.controller.selection, selectionBefore);

    await tester.tapAt(Offset(row.right - 8, row.center.dy));
    await tester.pump();
    expect(folds, [true, false]);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets(
    'quick taps on the row and a checkbox select nothing',
    (tester) async {
      final state = await pumpNote(tester, groceries);
      final row = find.byType(CheckedFoldRow);
      final selectionBefore = state.controller.selection;

      await tester.tap(row);
      await tester.pump(const Duration(milliseconds: 60));
      expect(checkboxOf('Eggs'), findsNothing);
      final finger = await tester.startGesture(tester.getCenter(row));
      await tester.pump(const Duration(milliseconds: 160));
      await finger.up();
      await tester.pump(const Duration(milliseconds: 60));
      expect(checkboxOf('Eggs'), findsOneWidget);
      await tester.tap(checkboxOf('Coffee beans'));
      await tester.pump(const Duration(milliseconds: 60));

      expect(folds, [true, false]);
      expect('"list":"checked"'.allMatches(state.getContent()), hasLength(3));
      expect(focus.hasFocus, isFalse);
      expect(state.controller.selection, selectionBefore);
      await tester.pump(const Duration(seconds: 1));
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('a tap on the row under a selection handle folds', (
    tester,
  ) async {
    final state = await pumpNote(tester, groceries);
    focus.requestFocus();
    final words = state.getPlainText().indexOf('Coffee beans');
    state.controller.updateSelection(
      TextSelection(baseOffset: words, extentOffset: words + 'Coffee'.length),
      ChangeSource.local,
    );
    await tester.pumpAndSettle();
    final row = tester.getRect(find.byType(CheckedFoldRow));
    final handleArea = find.descendant(
      of: find.byType(TextHandle).last,
      matching: find.byType(RawGestureDetector),
    );
    final covered = tester.getRect(handleArea.first).intersect(row);
    expect(covered.width, greaterThan(0));
    expect(covered.height, greaterThan(0));

    // Beside the handle itself, which takes its own taps.
    await tester.tapAt(covered.bottomRight - const Offset(4, 4));
    await tester.pumpAndSettle();

    expect(folds, [true]);
  });

  testWidgets('a note you can only view folds too', (tester) async {
    await pumpNote(tester, groceries, canEdit: false);

    await tester.tap(find.byType(CheckedFoldRow));
    await tester.pump();

    expect(folds, [true]);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('an item ticked while folded joins the folded ones', (
    tester,
  ) async {
    final state = await pumpNote(tester, groceries, folded: true);
    expect(find.text('2 checked items'), findsOneWidget);

    await tester.tap(checkboxOf('Oat milk'));
    await tester.pump();
    expect(checkboxOf('Oat milk'), findsOneWidget);
    await tester.pump(AnchorTokens.motionDurationSinkDelay);

    expect(find.text('3 checked items'), findsOneWidget);
    expect(checkboxOf('Oat milk'), findsNothing);
    expect(state.getPlainText(), startsWith('Coffee beans\nEggs\nButter\nOat'));
    expect(folds, isEmpty);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('ticking the item the caret is in while folded leaves the fold '
      'and puts the caret in the last open item', (tester) async {
    final state = await pumpNote(tester, groceries, folded: true);
    focus.requestFocus();
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 3),
      ChangeSource.local,
    );
    await tester.pump();

    await tester.tap(checkboxOf('Oat milk'));
    await tester.pump(AnchorTokens.motionDurationSinkDelay);
    await tester.pump(const Duration(milliseconds: 400));

    expect(folds, isEmpty);
    expect(checkboxOf('Oat milk'), findsNothing);
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 'Coffee beans'.length),
    );
  });

  testWidgets('ticking the item the caret is in and Undo keep the fold in a '
      'list that ends the note', (tester) async {
    final state = await pumpNote(
      tester,
      groceries.take(4).toList(),
      folded: true,
    );
    focus.requestFocus();
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 'Oat milk'.length),
      ChangeSource.local,
    );
    await tester.pump();

    await tester.tap(checkboxOf('Oat milk'));
    await tester.pump(AnchorTokens.motionDurationSinkDelay);
    await tester.pump(const Duration(milliseconds: 400));

    expect(folds, isEmpty);
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 'Coffee beans'.length),
    );
    state.controller.undo();
    await tester.pump(const Duration(milliseconds: 400));

    expect(folds, isEmpty);
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 'Oat milk'.length),
    );

    state.controller.redo();
    await tester.pump(const Duration(milliseconds: 400));

    expect(folds, isEmpty);
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 'Coffee beans'.length),
    );
  });

  testWidgets('ticking the last open item while only reading keeps the fold', (
    tester,
  ) async {
    final state = await pumpNote(tester, const [
      ('Eggs', 'unchecked', 0),
      ('Butter', 'checked', 0),
      ('Honey', 'checked', 0),
    ], folded: true);

    await tester.tap(checkboxOf('Eggs'));
    await tester.pump(AnchorTokens.motionDurationSinkDelay);
    await tester.pump(const Duration(milliseconds: 400));

    expect(state.getPlainText(), 'Butter\nHoney\nEggs');
    expect(folds, isEmpty);
    expect(checkboxOf('Eggs'), findsNothing);
  });

  testWidgets('ticking the last open item with the caret in it unfolds it', (
    tester,
  ) async {
    final state = await pumpNote(tester, const [
      ('Eggs', 'unchecked', 0),
      ('Butter', 'checked', 0),
      ('Honey', 'checked', 0),
    ], folded: true);
    focus.requestFocus();
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 'Eggs'.length),
      ChangeSource.local,
    );
    await tester.pump();

    await tester.tap(checkboxOf('Eggs'));
    await tester.pump(AnchorTokens.motionDurationSinkDelay);
    await tester.pump(const Duration(milliseconds: 400));

    expect(folds, [false]);
    expect(
      state.controller.selection,
      const TextSelection.collapsed(offset: 'Butter\nHoney\nEggs'.length),
    );
  });

  testWidgets('the caret reaching a folded item unfolds it', (tester) async {
    final state = await pumpNote(tester, groceries, folded: true);
    focus.requestFocus();
    await tester.pump();
    final text = state.controller.document.toPlainText();

    state.controller.updateSelection(
      TextSelection.collapsed(offset: text.indexOf('Butter') + 2),
      ChangeSource.local,
    );
    await tester.pump();

    expect(folds, [false]);
    expect(checkboxOf('Butter'), findsOneWidget);
  });

  testWidgets('Backspace at the start of the line under folded items '
      'unfolds them', (tester) async {
    final state = await pumpNote(tester, groceries, folded: true);
    final start = state.controller.document.toPlainText().indexOf('After');
    state.controller.updateSelection(
      TextSelection.collapsed(offset: start),
      ChangeSource.local,
    );
    await tester.pump();
    expect(folds, isEmpty);

    state.controller.replaceText(
      start - 1,
      1,
      '',
      TextSelection.collapsed(offset: start - 1),
    );
    await tester.pump();
    await tester.pump();

    expect(state.getPlainText(), contains('ButterAfter the list'));
    expect(folds, [false]);
    expect(checkboxOf('ButterAfter the list'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Undo that puts the caret in a folded item unfolds it', (
    tester,
  ) async {
    final state = await pumpNote(tester, groceries);
    final end = state.controller.document.toPlainText().indexOf('Butter') + 6;
    state.controller.replaceText(
      end,
      0,
      's',
      TextSelection.collapsed(offset: end + 1),
    );
    await tester.pump(const Duration(seconds: 1));
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 0),
      ChangeSource.local,
    );
    await tester.tap(find.byType(CheckedFoldRow));
    await tester.pump();
    expect(folds, [true]);

    state.controller.undo();
    await tester.pump();
    await tester.pump();

    expect(state.getPlainText(), contains('Butter\n'));
    expect(folds, [true, false]);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('going on at the end stops before folded items there', (
    tester,
  ) async {
    final state = await pumpNote(tester, const [
      ('Oat milk', 'unchecked', 0),
      ('Eggs', 'checked', 0),
      ('Butter', 'checked', 0),
    ], folded: true);
    final text = state.controller.document.toPlainText();

    state.focusEnd();
    await tester.pump();

    expect(folds, isEmpty);
    expect(
      state.selection,
      TextSelection.collapsed(offset: text.indexOf('Oat milk') + 8),
    );
  });

  testWidgets('Enter twice above folded items goes on below them and keeps the '
      'fold', (tester) async {
    final state = await pumpNote(tester, const [
      ('Oat milk', 'unchecked', 0),
      ('Eggs', 'checked', 0),
      ('Butter', 'checked', 0),
    ], folded: true);
    var caret = 'Oat milk'.length;
    state.controller.updateSelection(
      TextSelection.collapsed(offset: caret),
      ChangeSource.local,
    );
    await tester.pump();

    for (var enters = 0; enters < 2; enters++) {
      state.controller.replaceText(
        caret,
        0,
        '\n',
        TextSelection.collapsed(offset: ++caret),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(folds, isEmpty);
    expect(state.getPlainText(), 'Oat milk\nEggs\nButter');
    expect(
      state.selection,
      TextSelection.collapsed(offset: state.controller.document.length - 1),
    );

    state.controller.undo();
    await tester.pump(const Duration(milliseconds: 500));
    expect(folds, isEmpty);
    expect(state.selection, TextSelection.collapsed(offset: caret - 1));
  });

  testWidgets('typing at the end of the last open item keeps the fold', (
    tester,
  ) async {
    final state = await pumpNote(tester, const [
      ('Oat milk', 'unchecked', 0),
      ('Eggs', 'checked', 0),
      ('Butter', 'checked', 0),
    ], folded: true);
    const end = 'Oat milk'.length;
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: end),
      ChangeSource.local,
    );
    await tester.pump();

    state.controller.replaceText(
      end,
      0,
      's',
      const TextSelection.collapsed(offset: end + 1),
    );
    await tester.pump();
    state.controller.replaceText(
      end + 1,
      0,
      '\n',
      const TextSelection.collapsed(offset: end + 2),
    );
    await tester.pump();

    expect(folds, isEmpty);
    expect(find.text('2 checked items'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
  });

  group('checked sub-items', () {
    const trip = [
      '[ ]Trip',
      '  [ ]Map',
      '  [ ]Tent',
      '  [x]Coat',
      '  [x]Bag',
      '[ ]Home',
      '  [ ]Plants',
      '  [x]Key',
      '[ ]Shop',
      '[x]Bank',
      '  [x]Card',
      '[x]Mail',
      'After the list',
    ];
    const tripFolded = [
      '[ ]Trip',
      '  [ ]Map',
      '  [ ]Tent',
      '  > 2',
      '[ ]Home',
      '  [ ]Plants',
      '  > 1',
      '[ ]Shop',
      '> 3',
      'After the list',
    ];

    late RichTextEditorState editor;

    Future<void> open(
      WidgetTester tester,
      List<String> rows, {
      bool isFolded = true,
    }) async {
      editor = await pumpNote(tester, linesOf(rows), folded: isFolded);
      focus.requestFocus();
      await tester.pump();
    }

    List<String> saved() => [
      for (final line in parseDocumentLines(editor.controller.document))
        '${'  ' * line.indent}'
            '${line.isChecklist ? '[${line.isChecked ? 'x' : ' '}]' : ''}'
            '${editor.textIn(TextRange(start: line.startOffset, end: line.startOffset + line.length - 1))}',
    ];

    /// The lines and rows from top to bottom, with "> 2" for a row of two.
    List<String> shown(WidgetTester tester) {
      final rows = <(double, String)>[];
      for (final line in saved()) {
        final words = line.replaceFirst(RegExp(r'^ *\[.\]'), '');
        final rect = textOf(tester, words);
        if (rect.height > 1) rows.add((rect.top, line));
      }
      for (final row in find.byType(CheckedFoldRow).evaluate()) {
        final widget = row.widget as CheckedFoldRow;
        final level = widget.left / AnchorTokens.sizeListIndent;
        rows.add((
          tester.getTopLeft(find.byWidget(widget)).dy,
          '${'  ' * level.round()}> ${widget.count}',
        ));
      }
      rows.sort((a, b) => a.$1.compareTo(b.$1));
      return [for (final (_, row) in rows) row];
    }

    int offsetOf(String words) =>
        editor.controller.document.toPlainText().indexOf(words);

    /// The words of the caret's line with "|" where the caret is.
    String caret() {
      final at = editor.selection.baseOffset;
      final text = editor.controller.document.toPlainText();
      final start = text.lastIndexOf('\n', at - 1) + 1;
      return '${text.substring(start, at)}|'
          '${text.substring(at, text.indexOf('\n', at))}';
    }

    Future<void> putCaret(
      WidgetTester tester,
      String words, {
      bool atStart = false,
    }) async {
      editor.controller.updateSelection(
        TextSelection.collapsed(
          offset: offsetOf(words) + (atStart ? 0 : words.length),
        ),
        ChangeSource.local,
      );
      await tester.pump();
    }

    Future<void> type(WidgetTester tester, String text) async {
      for (final character in text.split('')) {
        final at = editor.selection.baseOffset;
        editor.controller.replaceText(
          at,
          0,
          character,
          TextSelection.collapsed(offset: at + 1),
        );
        await tester.pump(const Duration(milliseconds: 500));
      }
    }

    Future<void> indent(WidgetTester tester, {bool increase = true}) async {
      editor.controller.indentSelection(increase);
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> tick(WidgetTester tester, String words) async {
      await tester.tap(checkboxOf(words));
      await tester.pump(AnchorTokens.motionDurationSinkDelay);
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('fold under a row of their own on each level', (tester) async {
      await open(tester, trip, isFolded: false);
      expect(shown(tester), [
        '[ ]Trip',
        '  [ ]Map',
        '  [ ]Tent',
        '  > 2',
        '  [x]Coat',
        '  [x]Bag',
        '[ ]Home',
        '  [ ]Plants',
        '  > 1',
        '  [x]Key',
        '[ ]Shop',
        '> 3',
        '[x]Bank',
        '  [x]Card',
        '[x]Mail',
        'After the list',
      ]);

      await tester.tap(find.byType(CheckedFoldRow).first);
      await tester.pump();
      expect(shown(tester), tripFolded);

      await tester.tap(find.byType(CheckedFoldRow).at(1));
      await tester.pump();
      expect(shown(tester), hasLength(trip.length + 3));
      expect(folds, [true, false]);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('open and fold together, also in a note you can only view', (
      tester,
    ) async {
      editor = await pumpNote(
        tester,
        linesOf(trip),
        folded: true,
        canEdit: false,
      );
      expect(shown(tester), tripFolded);

      await tester.tap(find.byType(CheckedFoldRow).at(1));
      await tester.pump();
      expect(folds, [false]);
      expect(checkboxOf('Coat'), findsOneWidget);
      expect(checkboxOf('Mail'), findsOneWidget);

      await tester.tap(find.byType(CheckedFoldRow).first);
      await tester.pump();
      expect(folds, [false, true]);
      expect(shown(tester), tripFolded);
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('never come back into view as others are ticked', (
      tester,
    ) async {
      await open(tester, trip);

      await tick(tester, 'Map');
      expect(shown(tester), [
        '[ ]Trip',
        '  [ ]Tent',
        '  > 3',
        '[ ]Home',
        '  [ ]Plants',
        '  > 1',
        '[ ]Shop',
        '> 3',
        'After the list',
      ]);
      await tick(tester, 'Trip');
      expect(shown(tester), [
        '[ ]Home',
        '  [ ]Plants',
        '  > 1',
        '[ ]Shop',
        '[x]Trip',
        '  [ ]Tent',
        '  > 3',
        '> 3',
        'After the list',
      ]);
      await tick(tester, 'Tent');
      expect(shown(tester), [
        '[ ]Home',
        '  [ ]Plants',
        '  > 1',
        '[ ]Shop',
        '> 8',
        'After the list',
      ]);
      await tick(tester, 'Plants');
      expect(shown(tester), [
        '[ ]Home',
        '  > 2',
        '[ ]Shop',
        '> 8',
        'After the list',
      ]);
      expect(folds, isEmpty);
    });

    testWidgets('stay folded while an item above them is typed', (
      tester,
    ) async {
      await open(tester, trip);
      await putCaret(tester, 'Tent');
      await type(tester, 's\nLamp');

      expect(saved().take(5), [
        '[ ]Trip',
        '  [ ]Map',
        '  [ ]Tents',
        '  [ ]Lamp',
        '  [x]Coat',
      ]);
      expect(folds, isEmpty);
    });

    testWidgets('stay with their parent when Enter opens the next one', (
      tester,
    ) async {
      await open(tester, const [
        '[ ]Trip',
        '  [x]Coat',
        '  [x]Bag',
        '[ ]Home',
        '[x]Bank',
      ]);
      await putCaret(tester, 'Trip');
      await type(tester, '\nLamp');

      expect(shown(tester), ['[ ]Trip', '  > 2', '[ ]Lamp', '[ ]Home', '> 1']);
      expect(folds, isEmpty);

      while (editor.controller.hasUndo) {
        editor.controller.undo();
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(shown(tester), ['[ ]Trip', '  > 2', '[ ]Home', '> 1']);
      expect(caret(), 'Trip|');
      expect(folds, isEmpty);
    });

    testWidgets('stay with their parent when Enter goes on at the end of the '
        'note', (tester) async {
      await open(tester, const ['[ ]Trip', '  [ ]Bags', '    [x]Tag']);
      await putCaret(tester, 'Bags');
      await type(tester, '\nLamp');

      expect(saved(), ['[ ]Trip', '  [ ]Bags', '    [x]Tag', '  [ ]Lamp']);
      expect(folds, isEmpty);
    });

    testWidgets('go up a level with an empty item', (tester) async {
      await open(tester, const [
        '[ ]Trip',
        '  [ ]Bags',
        '    [x]Tag',
        '  [x]Coat',
        '[ ]Home',
      ]);
      await putCaret(tester, 'Bags');
      for (var letters = 0; letters < 4; letters++) {
        final at = editor.selection.baseOffset;
        editor.controller.replaceText(
          at - 1,
          1,
          '',
          TextSelection.collapsed(offset: at - 1),
        );
        await tester.pump();
      }
      await type(tester, '\nLamp');

      expect(saved(), [
        '[ ]Trip',
        '  [x]Coat',
        '[ ]Lamp',
        '  [x]Tag',
        '[ ]Home',
      ]);
      expect(folds, isEmpty);
    });

    const shopInHome = [
      '[ ]Trip',
      '  [ ]Map',
      '  [ ]Tent',
      '  [x]Coat',
      '  [x]Bag',
      '[ ]Home',
      '  [ ]Plants',
      '  [ ]Shop',
      '  [x]Key',
      '[x]Bank',
      '  [x]Card',
      '[x]Mail',
      'After the list',
    ];

    testWidgets('stay below an item that joins their level and leaves it', (
      tester,
    ) async {
      await open(tester, trip);
      for (final atStart in [false, true]) {
        await putCaret(tester, 'Shop', atStart: atStart);
        final before = caret();

        await indent(tester);
        expect(saved(), shopInHome);
        expect(caret(), before);

        await indent(tester, increase: false);
        expect(saved(), trip);
        expect(caret(), before);
      }
      expect(folds, isEmpty);
    });

    testWidgets('stay in place as Tab on a keyboard moves an item', (
      tester,
    ) async {
      await open(tester, trip);
      await putCaret(tester, 'Shop', atStart: true);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 500));
      expect(saved(), shopInHome);
      expect(caret(), '|Shop');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
      await tester.pump(const Duration(milliseconds: 500));
      expect(saved(), trip);
      expect(caret(), '|Shop');
      expect(folds, isEmpty);
    });

    testWidgets('stay with their parent when an item above them moves out', (
      tester,
    ) async {
      const tentOutside = [
        '[ ]Trip',
        '  [ ]Map',
        '  [x]Coat',
        '  [x]Bag',
        '[ ]Tent',
        '[ ]Home',
      ];
      await open(tester, trip);
      await putCaret(tester, 'Tent');
      await indent(tester, increase: false);
      expect(saved().take(6), tentOutside);
      expect(caret(), 'Tent|');

      editor.controller.undo();
      await tester.pump(const Duration(milliseconds: 500));
      expect(saved(), trip);
      expect(caret(), 'Tent|');

      editor.controller.redo();
      await tester.pump(const Duration(milliseconds: 500));
      expect(saved().take(6), tentOutside);
      expect(caret(), 'Tent|');
      expect(folds, isEmpty);
    });

    testWidgets('stay with their parent on Backspace at the start of an item '
        'above them', (tester) async {
      await open(tester, trip);
      await putCaret(tester, 'Tent', atStart: true);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump(const Duration(milliseconds: 500));

      expect(saved().take(5), [
        '[ ]Trip',
        '  [ ]Map',
        '  [x]Coat',
        '  [x]Bag',
        '[ ]Tent',
      ]);
      expect(caret(), '|Tent');
      expect(folds, isEmpty);
    });

    testWidgets('stay with their parent when Enter leaves an empty item', (
      tester,
    ) async {
      await open(tester, trip);
      await putCaret(tester, 'Tent');
      await type(tester, '\n\nLamp');

      expect(shown(tester).take(6), [
        '[ ]Trip',
        '  [ ]Map',
        '  [ ]Tent',
        '  > 2',
        '[ ]Lamp',
        '[ ]Home',
      ]);
      expect(folds, isEmpty);
    });

    testWidgets('go along when several selected items move', (tester) async {
      await open(tester, trip);
      editor.controller.updateSelection(
        TextSelection(
          baseOffset: offsetOf('Map'),
          extentOffset: offsetOf('Tent') + 'Tent'.length,
        ),
        ChangeSource.local,
      );
      await indent(tester, increase: false);

      expect(saved().take(5), [
        '[ ]Trip',
        '  [x]Coat',
        '  [x]Bag',
        '[ ]Map',
        '[ ]Tent',
      ]);
      expect(editor.textIn(editor.selection), 'Map\nTent');
      expect(folds, isEmpty);
    });

    testWidgets('are stepped over by the caret', (tester) async {
      await open(tester, trip);
      for (final (from, atStart, key, to) in [
        ('Tent', false, LogicalKeyboardKey.arrowRight, '|Home'),
        ('Home', true, LogicalKeyboardKey.arrowLeft, 'Tent|'),
        ('Tent', false, LogicalKeyboardKey.arrowDown, '|Home'),
        ('Home', false, LogicalKeyboardKey.arrowUp, 'Tent|'),
        ('Shop', false, LogicalKeyboardKey.arrowRight, '|After the list'),
        ('After the list', true, LogicalKeyboardKey.arrowLeft, 'Shop|'),
      ]) {
        await putCaret(tester, from, atStart: atStart);
        await tester.sendKeyEvent(key);
        await tester.pump();
        expect(caret(), to, reason: '${key.keyLabel} from $from');
      }
      expect(folds, isEmpty);
    });

    testWidgets('are stepped over by a caret the on-screen keyboard moves', (
      tester,
    ) async {
      await open(tester, trip);
      for (final (from, atStart, step, to) in [
        ('Tent', false, 1, '|Home'),
        ('Home', true, -1, 'Tent|'),
      ]) {
        await putCaret(tester, from, atStart: atStart);
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: editor.controller.document.toPlainText(),
            selection: TextSelection.collapsed(
              offset: editor.selection.baseOffset + step,
            ),
          ),
        );
        await tester.pump();
        expect(caret(), to);
        expect(
          tester.testTextInput.editingState?['selectionBase'],
          editor.selection.baseOffset,
        );
      }
      expect(folds, isEmpty);
    });

    /// The two steps in which an iPhone's keyboard sends Backspace.
    Future<void> backspaceOnIPhone(WidgetTester tester) async {
      final text = editor.controller.document.toPlainText();
      final at = editor.selection.baseOffset;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text,
          selection: TextSelection(baseOffset: at - 1, extentOffset: at),
        ),
      );
      await tester.pump();
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: text.replaceRange(at - 1, at, ''),
          selection: TextSelection.collapsed(offset: at - 1),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));
    }

    testWidgets("stay folded on an iPhone's Backspace in the item below them", (
      tester,
    ) async {
      await open(tester, trip);
      await putCaret(tester, 'Home', atStart: true);
      await backspaceOnIPhone(tester);

      expect(saved().skip(4).take(3), ['  [x]Bag', 'Home', '  [ ]Plants']);
      expect(caret(), '|Home');
      expect(folds, isEmpty);
    });

    testWidgets("open when an iPhone's Backspace joins a line to them", (
      tester,
    ) async {
      await open(tester, trip);
      await putCaret(tester, 'After the list', atStart: true);
      await backspaceOnIPhone(tester);

      expect(saved().last, '[x]MailAfter the list');
      expect(caret(), 'Mail|After the list');
      expect(folds, [false]);
    });

    testWidgets('are passed by the caret an iPhone moves with the space bar', (
      tester,
    ) async {
      await open(tester, trip);
      await putCaret(tester, 'Map');

      Future<void> dragSpaceBar(String state, double y) async {
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.textInput.name,
          SystemChannels.textInput.codec.encodeMethodCall(
            MethodCall('TextInputClient.updateFloatingCursor', [
              -1,
              'FloatingCursorDragState.$state',
              {'X': 0.0, 'Y': y},
            ]),
          ),
          (_) {},
        );
        await tester.pump();
      }

      Future<List<String>> passed(Iterable<double> places) async {
        final lines = <String>[];
        for (final y in places) {
          await dragSpaceBar('update', y);
          final line = caret().replaceFirst('|', '');
          if (lines.lastOrNull != line) lines.add(line);
        }
        return lines;
      }

      final distance =
          textOf(tester, 'After the list').top - textOf(tester, 'Map').top;
      final down = [for (var y = 0.0; y <= distance; y += 4) y];
      const lines = ['Map', 'Tent', 'Home', 'Plants', 'Shop', 'After the list'];
      await dragSpaceBar('start', 0);
      expect(await passed(down), lines);
      expect(await passed(down.reversed), lines.reversed);

      await dragSpaceBar('end', 0);
      await tester.pumpAndSettle();
      expect(folds, isEmpty);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets('leave the caret in place when nothing comes after them', (
      tester,
    ) async {
      await open(tester, const ['[ ]Trip', '  [x]Coat']);
      await putCaret(tester, 'Trip');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();

      expect(caret(), 'Trip|');
      expect(folds, isEmpty);
    });

    testWidgets('ticking the only sub-item the caret is in moves it to the '
        'parent, and Undo back', (tester) async {
      await open(tester, const ['[ ]Trip', '  [ ]Coat', '[ ]Home']);
      await putCaret(tester, 'Coat');
      await tick(tester, 'Coat');

      expect(shown(tester), ['[ ]Trip', '  > 1', '[ ]Home']);
      expect(caret(), 'Trip|');

      editor.controller.undo();
      await tester.pump(const Duration(milliseconds: 500));
      expect(shown(tester), ['[ ]Trip', '  [ ]Coat', '[ ]Home']);
      expect(caret(), 'Coat|');
      expect(folds, isEmpty);
    });

    testWidgets('ticking the last open one folds its checked parent, and Undo '
        'brings the caret back to it', (tester) async {
      const bank = ['[ ]Home', '[x]Bank', '  [ ]Card'];
      await open(tester, bank);
      await putCaret(tester, 'Bank');
      await tick(tester, 'Card');
      expect(shown(tester), ['[ ]Home', '> 2']);
      expect(caret(), 'Home|');

      editor.controller.undo();
      await tester.pump(const Duration(milliseconds: 500));
      expect(shown(tester), bank);
      expect(caret(), 'Bank|');
      expect(folds, isEmpty);
    });

    testWidgets('a new item at the end goes below folded sub-items', (
      tester,
    ) async {
      for (final (rows, expected) in [
        (
          ['[ ]Trip', '  [x]Coat', '  [x]Bag'],
          ['[ ]Trip', '  [x]Coat', '  [x]Bag', '[ ]'],
        ),
        (
          ['[ ]Trip', '  [ ]Bags', '    [x]Tag'],
          ['[ ]Trip', '  [ ]Bags', '    [x]Tag', '  [ ]'],
        ),
        (
          ['[ ]Trip', '  [x]Coat', '[x]Bank', '  [x]Card'],
          ['[ ]Trip', '  [x]Coat', '[ ]', '[x]Bank', '  [x]Card'],
        ),
      ]) {
        await pumpNote(tester, linesOf(rows), folded: true).then((state) {
          editor = state;
        });
        editor.applyLineKind(LineKind.checklist);
        await tester.pump(const Duration(milliseconds: 500));

        expect(saved(), expected);
        expect(caret(), '|');
        expect(folds, isEmpty);
        await tester.pumpWidget(const SizedBox());
      }
    });
  });

  group('the fold is kept on this device per note', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test('starts from what the app read at start', () {
      final container = ProviderContainer(
        overrides: [
          appBootstrapProvider.overrideWithValue(
            const AppBootstrap(foldedChecklistNotes: ['n1']),
          ),
        ],
      );
      addTearDown(container.dispose);
      expect(container.read(checkedFoldsProvider), {'n1'});
    });

    test('a fold and an unfold are saved', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final folds = container.read(checkedFoldsProvider.notifier);

      await folds.setFolded('n1', isFolded: true);
      await folds.setFolded('n2', isFolded: true);
      await folds.setFolded('n1', isFolded: false);

      expect(container.read(checkedFoldsProvider), {'n2'});
      final saved = await container
          .read(preferencesRepositoryProvider)
          .getFoldedChecklistNotes();
      expect(saved, ['n2']);
    });
  });
}
