import 'dart:convert';

import 'package:anchor/features/home_widget/domain/widget_check.dart';
import 'package:anchor/features/home_widget/domain/widget_snapshot.dart';
import 'package:anchor/features/notes/domain/note_blocks.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _line(String text, [Map<String, Object?>? attributes]) => {
  'insert': text,
  'attributes': ?attributes,
};

WidgetCheckAction _tick(int index, String text, {bool isDone = true}) =>
    WidgetCheckAction(noteId: 'n', index: index, text: text, isDone: isDone);

List<(String, bool)> _items(String content) => [
  for (final block in parseNoteBlocks(content))
    if (block.type == BlockType.check) (block.text, block.done),
];

void main() {
  final groceries = jsonEncode({
    'ops': [
      _line('Groceries\n'),
      _line('Milk'),
      _line('\n', {'list': 'unchecked'}),
      _line('Bread', {'bold': true}),
      _line('\n', {'list': 'unchecked'}),
      _line('Eggs'),
      _line('\n', {'list': 'checked'}),
    ],
  });

  test('ticks and unticks the item on its line', () {
    final ticked = applyCheckAction(groceries, _tick(2, 'Bread'))!;
    expect(_items(ticked), [('Milk', false), ('Bread', true), ('Eggs', true)]);
    expect(jsonDecode(ticked), isA<Map<String, Object?>>());
    expect(
      parseNoteBlocks(ticked)[2].runs.single.bold,
      isTrue,
      reason: 'the words keep their style',
    );

    final unticked = applyCheckAction(
      groceries,
      _tick(3, 'Eggs', isDone: false),
    )!;
    expect(_items(unticked).last, ('Eggs', false));
  });

  test('finds the item by its text when lines moved', () {
    final ticked = applyCheckAction(groceries, _tick(0, 'Bread'))!;
    expect(_items(ticked), [('Milk', false), ('Bread', true), ('Eggs', true)]);
  });

  test('ticks a long item by the shortened text its widget got', () {
    final item = 'x' * 200;
    final content = jsonEncode({
      'ops': [
        _line(item),
        _line('\n', {'list': 'unchecked'}),
      ],
    });
    final sent = widgetItemText(item);
    expect(sent, hasLength(maxWidgetLineLength));
    expect(_items(applyCheckAction(content, _tick(0, sent))!), [(item, true)]);
  });

  test('changes nothing when the item is gone or already ticked', () {
    expect(applyCheckAction(groceries, _tick(1, 'Butter')), isNull);
    expect(applyCheckAction(groceries, _tick(3, 'Eggs')), isNull);
    expect(applyCheckAction('plain words', _tick(0, 'plain words')), isNull);
    expect(applyCheckAction(null, _tick(0, 'x')), isNull);
  });

  test('keeps a list-shaped note list-shaped', () {
    final content = jsonEncode([
      _line('A'),
      _line('\n', {'list': 'unchecked'}),
      _line('B'),
      _line('\n', {'list': 'unchecked'}),
    ]);
    final ticked = applyCheckAction(content, _tick(1, 'B'))!;
    expect(jsonDecode(ticked), isA<List<Object?>>());
    expect(_items(ticked), [('A', false), ('B', true)]);
  });

  test('splits an insert that holds the item and its newline', () {
    final content = jsonEncode([
      _line('Milk\n', {'list': 'unchecked'}),
      _line('Eggs\nTea\n', {'list': 'unchecked'}),
    ]);
    final ticked = applyCheckAction(content, _tick(1, 'Eggs'))!;
    expect(_items(ticked), [('Milk', false), ('Eggs', true), ('Tea', false)]);
  });

  test('reads actions the widgets write and skips broken ones', () {
    expect(
      WidgetCheckAction.fromJson({
        'type': 'check',
        'noteId': 'n',
        'index': 2,
        'text': 'Milk',
        'done': true,
      }),
      isA<WidgetCheckAction>()
          .having((a) => a.index, 'index', 2)
          .having((a) => a.isDone, 'isDone', true),
    );
    expect(WidgetCheckAction.fromJson({'type': 'other'}), isNull);
    expect(
      WidgetCheckAction.fromJson({'type': 'check', 'noteId': 'n'}),
      isNull,
    );
    expect(WidgetCheckAction.fromJson('nonsense'), isNull);
  });
}
