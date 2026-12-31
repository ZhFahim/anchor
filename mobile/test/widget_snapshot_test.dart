import 'dart:convert';

import 'package:anchor/features/home_widget/data/widget_snapshot_writer.dart';
import 'package:anchor/features/home_widget/domain/widget_check.dart';
import 'package:anchor/features/home_widget/domain/widget_snapshot.dart';
import 'package:anchor/features/notes/domain/note.dart';
import 'package:anchor/features/tags/domain/tag.dart';
import 'package:flutter_test/flutter_test.dart';

String _ops(List<Map<String, Object?>> ops) => jsonEncode(ops);

Map<String, Object?> _line(String text, [Map<String, Object?>? attributes]) => {
  'insert': text,
  'attributes': ?attributes,
};

List<Map<String, Object?>> _json(WidgetNoteLines lines) => [
  for (final line in lines.lines) line.toJson(),
];

Map<String, Object?> _decode(String json) =>
    jsonDecode(json) as Map<String, Object?>;

void main() {
  group('widgetLinesOf', () {
    test('keeps each kind of line and leaves out blank ones', () {
      final lines = widgetLinesOf(
        _ops([
          _line('Trip'),
          _line('\n', {'header': 1}),
          _line('\n'),
          _line('Pack light\n'),
          _line('Socks'),
          _line('\n', {'list': 'bullet'}),
          _line('First'),
          _line('\n', {'list': 'ordered'}),
          _line('Second'),
          _line('\n', {'list': 'ordered'}),
          _line('Nested'),
          _line('\n', {'list': 'ordered', 'indent': 1}),
          _line('Be kind'),
          _line('\n', {'blockquote': true}),
        ]),
      );
      expect(_json(lines), [
        {'k': 'heading', 't': 'Trip'},
        {'k': 'text', 't': 'Pack light'},
        {'k': 'bullet', 't': 'Socks'},
        {'k': 'number', 't': 'First', 'm': '1.'},
        {'k': 'number', 't': 'Second', 'm': '2.'},
        {'k': 'number', 't': 'Nested', 'l': 1, 'm': 'a.'},
        {'k': 'quote', 't': 'Be kind'},
      ]);
      expect(lines.isCut, isFalse);
    });

    test('a ticked item stays in place; ticked ones at the end fold', () {
      final lines = widgetLinesOf(
        _ops([
          _line('Milk'),
          _line('\n', {'list': 'unchecked'}),
          _line('Bread'),
          _line('\n', {'list': 'checked'}),
          _line('Eggs'),
          _line('\n', {'list': 'unchecked'}),
          _line('Oil'),
          _line('\n', {'list': 'checked'}),
          _line('Salt'),
          _line('\n', {'list': 'checked'}),
        ]),
      );
      expect(_json(lines), [
        {'k': 'check', 't': 'Milk', 'd': false, 'i': 0},
        {'k': 'check', 't': 'Bread', 'd': true, 'i': 1},
        {'k': 'check', 't': 'Eggs', 'd': false, 'i': 2},
        {'k': 'folded', 'n': 2},
      ]);
      expect(lines.openCount, 2);
      expect(lines.checkedCount, 3);
    });

    test('ticked sub-items fold, a parent with an open one stays', () {
      final lines = widgetLinesOf(
        _ops([
          for (final (text, isDone, level) in [
            ('Trip', false, 0),
            ('Map', false, 1),
            ('Coat', true, 1),
            ('', true, 1),
            ('Bank', true, 0),
            ('Card', false, 1),
            ('Mail', true, 0),
            ('Stamp', true, 1),
          ]) ...[
            _line(text),
            _line('\n', {
              'list': isDone ? 'checked' : 'unchecked',
              if (level > 0) 'indent': level,
            }),
          ],
          _line('Notes\n'),
        ]),
      );
      expect(_json(lines), [
        {'k': 'check', 't': 'Trip', 'd': false, 'i': 0},
        {'k': 'check', 't': 'Map', 'd': false, 'i': 1, 'l': 1},
        {'k': 'check', 't': 'Bank', 'd': true, 'i': 4},
        {'k': 'check', 't': 'Card', 'd': false, 'i': 5, 'l': 1},
        {'k': 'folded', 'n': 3},
        {'k': 'text', 't': 'Notes'},
      ]);
      expect(lines.openCount, 3);
      expect(lines.checkedCount, 4);
    });

    test('item numbers count the lines before them, blank ones too', () {
      final lines = widgetLinesOf(
        _ops([
          _line('Title\n\n'),
          _line('Tea'),
          _line('\n', {'list': 'unchecked'}),
        ]),
      );
      expect(_json(lines).last, {'k': 'check', 't': 'Tea', 'd': false, 'i': 2});
    });

    test('cuts long notes and long lines', () {
      final lines = widgetLinesOf(
        _ops([
          for (var i = 0; i < maxWidgetLines + 5; i++) _line('Line $i\n'),
          _line('${'x' * 300}\n'),
        ]),
      );
      expect(lines.lines, hasLength(maxWidgetLines));
      expect(lines.isCut, isTrue);

      final long = widgetLinesOf(_ops([_line('${'y' * 300}\n')]));
      expect(
        (long.lines.single as WidgetTextLine).text,
        hasLength(maxWidgetLineLength),
      );
    });

    test('plain text and empty notes', () {
      expect(_json(widgetLinesOf('Just words')), [
        {'k': 'text', 't': 'Just words'},
      ]);
      expect(widgetLinesOf(null).lines, isEmpty);
    });
  });

  group('upcomingReminders', () {
    final now = DateTime(2026, 11, 25, 9);

    Note withReminder(String id, String at, [ReminderRecurrence? repeat]) =>
        Note(
          id: id,
          title: id,
          reminder: NoteReminder(
            remindAt: at,
            recurrence: repeat ?? ReminderRecurrence.none,
          ),
        );

    test('lists every ring in the window, soonest first', () {
      final rings = upcomingReminders([
        withReminder('later', '2026-11-27T10:00'),
        withReminder('past', '2026-11-24T10:00'),
        withReminder('daily', '2026-11-20T08:00', ReminderRecurrence.daily),
        const Note(id: 'none', title: 'none'),
      ], now: now);
      expect(rings.take(4).map((r) => (r.noteId, r.at)), [
        ('daily', DateTime(2026, 11, 26, 8)),
        ('daily', DateTime(2026, 11, 27, 8)),
        ('later', DateTime(2026, 11, 27, 10)),
        ('daily', DateTime(2026, 11, 28, 8)),
      ]);
      expect(rings.every((r) => r.at.isAfter(now)), isTrue);
      expect(rings.where((r) => r.noteId == 'past'), isEmpty);
      expect(rings.firstWhere((r) => r.noteId == 'daily').isRepeating, isTrue);
    });

    test('a daily reminder rings through the whole window', () {
      final rings = upcomingReminders([
        withReminder('daily', '2026-11-25T10:00', ReminderRecurrence.daily),
      ], now: now);
      expect(rings, hasLength(widgetReminderWindow.inDays));
      expect(rings.last.at.isBefore(now.add(widgetReminderWindow)), isTrue);
    });

    test('stops at the window and at the limit', () {
      final rings = upcomingReminders([
        for (var hour = 10; hour < 21; hour++)
          withReminder(
            'daily $hour',
            '2026-11-25T$hour:00',
            ReminderRecurrence.daily,
          ),
        withReminder('far', '2027-02-01T09:00'),
      ], now: now);
      expect(rings, hasLength(maxWidgetReminders));
      expect(rings.where((r) => r.noteId == 'far'), isEmpty);
    });
  });

  group('WidgetSnapshotWriter', () {
    final now = DateTime(2026, 11, 25, 9);
    final checklist = _ops([
      _line('Milk'),
      _line('\n', {'list': 'unchecked'}),
    ]);

    test('writes notes in the order given, with tags by name', () {
      final json = _decode(
        WidgetSnapshotWriter().build(
          isSignedIn: true,
          notes: [
            Note(
              id: 'b',
              title: 'Groceries',
              content: checklist,
              isPinned: true,
              background: 'color_yellow',
              tagIds: const ['t1'],
            ),
            const Note(id: 'a', title: '   '),
          ],
          tags: const [
            Tag(id: 't2', name: 'work'),
            Tag(id: 't1', name: 'Home'),
            Tag(id: 't3', name: 'Gone', isDeleted: true),
          ],
          pending: const [],
          now: now,
        ),
      );
      expect(json['version'], widgetSnapshotVersion);
      expect(json['signedIn'], isTrue);
      expect(json['tags'], [
        {'id': 't1', 'name': 'Home'},
        {'id': 't2', 'name': 'work'},
      ]);
      final notes = json['notes']! as List;
      expect(notes.map((n) => (n as Map)['id']), ['b', 'a']);
      expect(notes.first, {
        'id': 'b',
        'title': 'Groceries',
        'palette': 'yellow',
        'pinned': true,
        'canEdit': true,
        'reminder': false,
        'tagIds': ['t1'],
        'open': 1,
        'checked': 0,
        'more': false,
        'lines': [
          {'k': 'check', 't': 'Milk', 'd': false, 'i': 0},
        ],
      });
      expect((notes.last as Map)['title'], '');
      expect((notes.last as Map)['palette'], 'none');
    });

    test('writes only as many lines a note as its widgets can show', () {
      final long = _ops([
        for (var item = 0; item < 30; item++) ...[
          _line('Item $item'),
          _line('\n', {'list': 'unchecked'}),
        ],
      ]);
      List<Object?> linesOf(WidgetSnapshotWriter writer) {
        final json = _decode(
          writer.build(
            isSignedIn: true,
            notes: [Note(id: 'n', title: 'Long', content: long)],
            tags: const [],
            pending: const [],
            now: now,
          ),
        );
        final note = (json['notes']! as List).single as Map;
        return note['lines']! as List;
      }

      expect(linesOf(WidgetSnapshotWriter()), hasLength(30));
      expect(
        linesOf(WidgetSnapshotWriter(maxLinesPerNote: maxIosWidgetLines)),
        hasLength(maxIosWidgetLines),
      );
    });

    test('lays ticks the app has not applied yet over their notes', () {
      final writer = WidgetSnapshotWriter();
      final note = Note(id: 'n', title: 'List', content: checklist);
      String build(List<WidgetCheckAction> pending) => writer.build(
        isSignedIn: true,
        notes: [note],
        tags: const [],
        pending: pending,
        now: now,
      );
      Object? firstLine(String json) =>
          (((_decode(json)['notes']! as List).single as Map)['lines']! as List)
              .first;

      expect(firstLine(build(const [])), containsPair('d', false));
      expect(
        firstLine(
          build(const [
            WidgetCheckAction(
              noteId: 'n',
              index: 0,
              text: 'Milk',
              isDone: true,
            ),
          ]),
        ),
        {'k': 'folded', 'n': 1},
      );
      expect(firstLine(build(const [])), containsPair('d', false));
    });

    test('signed out writes no notes', () {
      final json = _decode(
        WidgetSnapshotWriter().build(
          isSignedIn: false,
          notes: [const Note(id: 'n', title: 'Secret')],
          tags: const [Tag(id: 't', name: 'Tag')],
          pending: const [],
          now: now,
        ),
      );
      expect(json['signedIn'], isFalse);
      expect(json['notes'], isEmpty);
      expect(json['tags'], isEmpty);
    });
  });
}
