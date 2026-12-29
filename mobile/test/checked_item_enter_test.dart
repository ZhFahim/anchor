import 'dart:convert';

import 'package:anchor/core/theme/legacy_material_bridge.dart';
import 'package:anchor/core/theme/tokens/anchor_tokens.dart';
import 'package:anchor/features/notes/presentation/editor/checklist_fold.dart';
import 'package:anchor/features/notes/presentation/editor/document_lines.dart';
import 'package:anchor/features/notes/presentation/editor/editor_palette.dart';
import 'package:anchor/features/notes/presentation/editor/rich_text_editor.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _plain = AnchorColors.light.notes['none']!;

final _palette = EditorPalette(
  muted: _plain.muted,
  surface: _plain.surface,
  border: _plain.border,
  background: _plain.bg,
  highlightFill: (name) => AnchorColors.light.highlights[name]!.fill,
  highlightInk: (name) => AnchorColors.light.highlights[name]!.ink!,
);

/// One line of a note as "  [x]Eggs": two spaces for each level, then "[ ]",
/// "[x]" or "- " for a list item. "|" is the caret.
final _line = RegExp(r'^((?:  )*)(\[[ x]\]|- )?(.*)$');

const _lists = {'[ ]': 'unchecked', '[x]': 'checked', '- ': 'bullet'};

String _contentOf(List<String> note) => jsonEncode({
  'ops': [
    for (final line in note.map((line) => _line.firstMatch(line)!)) ...[
      if (line.group(3)!.replaceAll('|', '') case final text
          when text.isNotEmpty)
        {'insert': text},
      {
        'insert': '\n',
        if (line.group(2) case final box?)
          'attributes': {
            'list': _lists[box],
            if (line.group(1)!.length ~/ 2 case final indent when indent > 0)
              'indent': indent,
          },
      },
    ],
  ],
});

int _caretOf(List<String> note) => note
    .map((line) => _line.firstMatch(line)!.group(3)!)
    .join('\n')
    .indexOf('|');

List<String> _noteOf(QuillController controller) {
  final text = controller.document.toPlainText();
  final caret = controller.selection.baseOffset;
  return [
    for (final line in parseDocumentLines(controller.document))
      [
        '  ' * line.indent,
        for (final MapEntry(:key, :value) in _lists.entries)
          if (value == line.listType) key,
        for (
          var at = line.startOffset;
          at < line.startOffset + line.length;
          at++
        )
          '${at == caret ? '|' : ''}${text[at] == '\n' ? '' : text[at]}',
      ].join(),
  ];
}

class _Host extends StatefulWidget {
  const _Host({
    required this.content,
    required this.isSorted,
    required this.focusNode,
  });

  final String content;
  final bool isSorted;
  final FocusNode focusNode;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  final _scroll = ScrollController();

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
      focusNode: widget.focusNode,
      scrollController: _scroll,
      palette: _palette,
      sortChecklistItems: widget.isSorted,
    ),
  );
}

void main() {
  Future<RichTextEditorState> pumpNote(
    WidgetTester tester,
    List<String> note, {
    required bool isSorted,
  }) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        builder: (context, child) => LegacyMaterialBridge(child: child!),
        localizationsDelegates:
            FlutterQuillLocalizations.localizationsDelegates,
        home: Scaffold(
          body: _Host(
            content: _contentOf(note),
            isSorted: isSorted,
            focusNode: focusNode,
          ),
        ),
      ),
    );
    focusNode.requestFocus();
    await tester.pump();
    final state = tester.state<RichTextEditorState>(
      find.byType(RichTextEditor),
    );
    state.controller.updateSelection(
      TextSelection.collapsed(offset: _caretOf(note)),
      ChangeSource.local,
    );
    await tester.pump();
    return state;
  }

  /// What a keyboard sends when it puts [text] in the place of the [replaced]
  /// characters before the caret, or of the selected ones.
  Future<void> type(
    WidgetTester tester,
    String text, {
    int replaced = 0,
  }) async {
    final state = tester.state<RichTextEditorState>(
      find.byType(RichTextEditor),
    );
    final value = state.controller.plainTextEditingValue;
    final start = value.selection.start - replaced;
    tester.testTextInput.updateEditingValue(
      TextEditingValue(
        text: value.text.replaceRange(start, value.selection.end, text),
        selection: TextSelection.collapsed(offset: start + text.length),
      ),
    );
    await tester.pump();
  }

  /// Enter with the caret where [note] has it, then one Undo and one Redo.
  Future<void> expectEnter(
    WidgetTester tester,
    List<String> note,
    List<String> expected, {
    required bool isSorted,
  }) async {
    final state = await pumpNote(tester, note, isSorted: isSorted);

    await type(tester, '\n');
    expect(_noteOf(state.controller), expected, reason: 'Enter in $note');
    final keyboard = tester.state<QuillRawEditorState>(
      find.byType(QuillRawEditor),
    );
    expect(
      keyboard.currentTextEditingValue,
      state.controller.plainTextEditingValue,
    );

    state.controller.undo();
    await tester.pump();
    expect(state.matchesContent(_contentOf(note)), isTrue, reason: 'Undo');
    expect(_noteOf(state.controller), note, reason: 'Undo');

    state.controller.redo();
    await tester.pump();
    expect(_noteOf(state.controller), expected, reason: 'Redo');
  }

  group('Enter in a checked item, with checked items kept at the bottom, '
      'puts an open one after the open ones', () {
    Future<void> expectSorted(
      WidgetTester tester,
      List<String> note,
      List<String> expected,
    ) => expectEnter(tester, note, expected, isSorted: true);

    testWidgets('from its end, its start or between its words', (tester) async {
      await expectSorted(
        tester,
        ['Shop', '[ ]Milk', '[ ]Tea', '[x]Eggs|', '[x]Bread', 'After'],
        ['Shop', '[ ]Milk', '[ ]Tea', '[ ]|', '[x]Eggs', '[x]Bread', 'After'],
      );
      await expectSorted(
        tester,
        ['[ ]Milk', '[x]Eggs', '[x]|Bread'],
        ['[ ]Milk', '[ ]|', '[x]Eggs', '[x]Bread'],
      );
      await expectSorted(
        tester,
        ['[ ]Milk', '[x]Eggs', '[x]Rye| bread'],
        ['[ ]Milk', '[ ]| bread', '[x]Eggs', '[x]Rye'],
      );
    });

    testWidgets('at the top when every item is checked', (tester) async {
      await expectSorted(
        tester,
        ['Shop', '[x]Milk', '[x]Eggs', '[x]Bread|'],
        ['Shop', '[ ]|', '[x]Milk', '[x]Eggs', '[x]Bread'],
      );
      await expectSorted(tester, ['[x]Milk|'], ['[ ]|', '[x]Milk']);
      await expectSorted(tester, ['[x]|Milk'], ['[ ]|', '[x]Milk']);
    });

    testWidgets('on its own level, and sub-items stay where they are', (
      tester,
    ) async {
      await expectSorted(
        tester,
        ['[ ]Trip', '  [ ]Bags', '  [x]Shoes|', '  [x]Coat', '[x]Home'],
        [
          '[ ]Trip',
          '  [ ]Bags',
          '  [ ]|',
          '  [x]Shoes',
          '  [x]Coat',
          '[x]Home',
        ],
      );
      await expectSorted(
        tester,
        ['[ ]Trip', '  [ ]Bags', '[x]Home|', '  [ ]Plants', '  [x]Keys'],
        ['[ ]Trip', '  [ ]Bags', '[ ]|', '[x]Home', '  [ ]Plants', '  [x]Keys'],
      );
      await expectSorted(
        tester,
        ['[x]Home', '  [x]Plants', '  [x]Keys|'],
        ['[x]Home', '  [ ]|', '  [x]Plants', '  [x]Keys'],
      );
    });

    testWidgets('in a list that was never sorted, to the end of the note', (
      tester,
    ) async {
      await expectSorted(
        tester,
        ['[x]Milk|', '[ ]Tea', '[x]Eggs', '[ ]Bread'],
        ['[x]Milk', '[ ]Tea', '[x]Eggs', '[ ]Bread', '[ ]|'],
      );
      await expectSorted(
        tester,
        ['[x]Oat| milk', '[ ]Tea', '[x]Eggs'],
        ['[x]Oat', '[ ]Tea', '[ ]| milk', '[x]Eggs'],
      );
      await expectSorted(
        tester,
        ['[x]Milk|', '[ ]Tea', '  - Green', 'After'],
        ['[x]Milk', '[ ]Tea', '  - Green', '[ ]|', 'After'],
      );
    });

    testWidgets('only in its own list', (tester) async {
      await expectSorted(
        tester,
        ['[ ]Milk', 'Then', '[x]Eggs|', 'Last', '[ ]Bread'],
        ['[ ]Milk', 'Then', '[ ]|', '[x]Eggs', 'Last', '[ ]Bread'],
      );
    });
  });

  testWidgets('Enter in a checked item, with checked items left where they '
      'are, opens the item below it', (tester) async {
    Future<void> expectInPlace(List<String> note, List<String> expected) =>
        expectEnter(tester, note, expected, isSorted: false);

    await expectInPlace(
      ['[ ]Milk', '[x]Eggs|', '[x]Bread'],
      ['[ ]Milk', '[x]Eggs', '[ ]|', '[x]Bread'],
    );
    await expectInPlace(['[x]Rye| bread'], ['[x]Rye', '[ ]| bread']);
    await expectInPlace(
      ['[x]Eggs', '[x]|Bread'],
      ['[x]Eggs', '[ ]', '[x]|Bread'],
    );
    await expectInPlace(
      ['[ ]Trip', '  [x]Bags|'],
      ['[ ]Trip', '  [x]Bags', '  [ ]|'],
    );
  });

  testWidgets('Enter in an open or an empty item stays as it was', (
    tester,
  ) async {
    for (final isSorted in [true, false]) {
      await expectEnter(
        tester,
        ['[ ]Milk|', '[x]Eggs'],
        ['[ ]Milk', '[ ]|', '[x]Eggs'],
        isSorted: isSorted,
      );
      await expectEnter(
        tester,
        ['[ ]Milk', '[x]|'],
        ['[ ]Milk', '|'],
        isSorted: isSorted,
      );
    }
  });

  testWidgets('Enter on an empty item moves it out a level, then out of the '
      'list, also in the middle of the list', (tester) async {
    await expectEnter(
      tester,
      ['[ ]Milk', '[ ]|', '[ ]Eggs'],
      ['[ ]Milk', '|', '[ ]Eggs'],
      isSorted: true,
    );
    await expectEnter(
      tester,
      ['[ ]Milk', '  [ ]|', '[ ]Eggs'],
      ['[ ]Milk', '[ ]|', '[ ]Eggs'],
      isSorted: true,
    );
    await expectEnter(
      tester,
      ['[ ]Milk', '  [ ]|'],
      ['[ ]Milk', '[ ]|'],
      isSorted: true,
    );
  });

  testWidgets('Enter on an empty item above checked ones steps out below them, '
      'so the checklist stays in one piece', (tester) async {
    Future<void> expectBelow(List<String> note, List<String> expected) =>
        expectEnter(tester, note, expected, isSorted: true);

    await expectBelow(
      ['[ ]Milk', '[ ]|', '[x]Eggs', '[x]Bread'],
      ['[ ]Milk', '[x]Eggs', '[x]Bread', '|'],
    );
    await expectBelow(
      ['[ ]|', '[x]Trip', '  [ ]Bags', '  - Passport', 'After'],
      ['[x]Trip', '  [ ]Bags', '  - Passport', '|', 'After'],
    );
    await expectBelow(
      ['[ ]Trip', '  [ ]|', '  [x]Bags', '[ ]Shop'],
      ['[ ]Trip', '  [x]Bags', '[ ]|', '[ ]Shop'],
    );
    await expectBelow(
      ['[ ]Trip', '  [ ]Bags', '    [ ]|', '    [x]Socks', '[x]Shop'],
      ['[ ]Trip', '  [ ]Bags', '    [x]Socks', '  [ ]|', '[x]Shop'],
    );
    await expectBelow(['[ ]|', '  [x]Eggs'], ['|', '  [x]Eggs']);
    await expectBelow(
      ['[ ]|', '[x]Eggs', '[ ]Milk'],
      ['|', '[x]Eggs', '[ ]Milk'],
    );
    await expectEnter(
      tester,
      ['[ ]Milk', '[ ]|', '[x]Eggs'],
      ['[ ]Milk', '|', '[x]Eggs'],
      isSorted: false,
    );
  });

  testWidgets('Enter twice at the end of a checklist goes on below it', (
    tester,
  ) async {
    for (final note in [
      ['[ ]Milk|', '[x]Eggs'],
      ['[ ]Milk', '[x]Eggs|'],
    ]) {
      final state = await pumpNote(tester, note, isSorted: true);
      for (final character in ['\n', '\n', 'H', 'i']) {
        await type(tester, character);
      }
      expect(_noteOf(state.controller), ['[ ]Milk', '[x]Eggs', 'Hi|']);
    }
  });

  testWidgets('words typed after Enter go into the open item, and Enter there '
      'adds the next one', (tester) async {
    final state = await pumpNote(tester, [
      '[ ]Milk',
      '[x]Eggs',
      '[x]Bread|',
    ], isSorted: true);

    for (final character in ['\n', 'T', 'e', 'a', '\n', 'J', 'a', 'm']) {
      await type(tester, character);
    }

    expect(_noteOf(state.controller), [
      '[ ]Milk',
      '[ ]Tea',
      '[ ]Jam|',
      '[x]Eggs',
      '[x]Bread',
    ]);
    expect(find.byType(CheckedFoldRow), findsOneWidget);
  });

  testWidgets('Undo right after quick typing takes one step at a time, with '
      'the caret where the words went in', (tester) async {
    const note = ['[ ]Milk', '[x]Eggs|', '[x]Bread'];
    final state = await pumpNote(tester, note, isSorted: true);
    for (final character in ['s', '\n', 'T']) {
      await type(tester, character);
    }

    state.controller.undo();
    expect(_noteOf(state.controller), [
      '[ ]Milk',
      '[ ]|',
      '[x]Eggss',
      '[x]Bread',
    ]);
    state.controller.undo();
    expect(_noteOf(state.controller), note);
    state.controller.redo();
    expect(_noteOf(state.controller), [
      '[ ]Milk',
      '[ ]|',
      '[x]Eggss',
      '[x]Bread',
    ]);
  });

  testWidgets('a word the keyboard corrects at Enter, and a selection Enter '
      'takes the place of', (tester) async {
    for (final (wrong, right) in [('Bred', 'Bread'), ('Alot', 'A lot')]) {
      final note = ['[ ]Milk', '[x]Eggs', '[x]$wrong|'];
      final state = await pumpNote(tester, note, isSorted: true);
      await type(tester, '$right\n', replaced: wrong.length);
      expect(_noteOf(state.controller), [
        '[ ]Milk',
        '[ ]|',
        '[x]Eggs',
        '[x]$right',
      ]);
      state.controller.undo();
      expect(_noteOf(state.controller), note);
    }

    for (final (words, selected, after) in [
      ('Rye |dark bread', 'dark', ['[ ]| bread', '[x]Rye ']),
      ('|Rye bread', 'Rye', ['[ ]|', '[x] bread']),
    ]) {
      final state = await pumpNote(tester, [
        '[ ]Milk',
        '[x]$words',
      ], isSorted: true);
      final start = state.selection.start;
      state.controller.updateSelection(
        TextSelection(baseOffset: start, extentOffset: start + selected.length),
        ChangeSource.local,
      );
      await tester.pump();
      await type(tester, '\n');
      expect(_noteOf(state.controller), ['[ ]Milk', ...after]);
    }
  });

  testWidgets('an address typed at the end of a checked item becomes a link', (
    tester,
  ) async {
    for (final isSorted in [true, false]) {
      final note = ['[ ]Milk', '[x]Eggs', '[x]See www.example.com|'];
      final state = await pumpNote(tester, note, isSorted: isSorted);

      await type(tester, '\n');

      final linked = state.controller.document.toDelta().toList().singleWhere(
        (op) => op.attributes?['link'] != null,
      );
      expect(linked.data, 'www.example.com');
      expect(linked.attributes, {'link': 'https://www.example.com'});
      expect(
        _noteOf(state.controller),
        isSorted
            ? ['[ ]Milk', '[ ]|', '[x]Eggs', '[x]See www.example.com']
            : ['[ ]Milk', '[x]Eggs', '[x]See www.example.com', '[ ]|'],
      );

      state.controller.undo();
      expect(state.getContent(), isNot(contains('link')));
      state.controller.undo();
      expect(state.matchesContent(_contentOf(note)), isTrue);
    }
  });

  testWidgets('the words after the caret keep their formatting, and so does '
      'what is typed next', (tester) async {
    final state = await pumpNote(tester, [
      '[ ]Milk',
      '[x]Eggs',
      '[x]Bread|',
    ], isSorted: true);
    state.controller.formatText(10, 'Bread'.length, Attribute.bold);
    state.controller.updateSelection(
      const TextSelection.collapsed(offset: 13),
      ChangeSource.local,
    );
    await tester.pump();

    await type(tester, '\n');
    await type(tester, '!');

    expect(_noteOf(state.controller), [
      '[ ]Milk',
      '[ ]!|ad',
      '[x]Eggs',
      '[x]Bre',
    ]);
    final bold = [
      for (final op in state.controller.document.toDelta().toList())
        if (op.attributes?['bold'] == true) op.data,
    ];
    expect(bold, ['!ad', 'Bre']);
  });
}
