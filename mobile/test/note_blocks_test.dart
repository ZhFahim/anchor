import 'package:anchor/features/notes/domain/note_blocks.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('decodeNoteOps', () {
    test('reads a delta stored with its ops key or as the bare list', () {
      const ops = [
        {'insert': 'hi\n'},
      ];
      expect(decodeNoteOps('{"ops":[{"insert":"hi\\n"}]}'), ops);
      expect(decodeNoteOps('[{"insert":"hi\\n"}]'), ops);
    });

    test('reads plain text as one insert ending the last line', () {
      expect(decodeNoteOps('milk\neggs'), [
        {'insert': 'milk\neggs\n'},
      ]);
      expect(decodeNoteOps('{"title":"x"}'), [
        {'insert': '{"title":"x"}\n'},
      ]);
    });

    test('has no ops for blank content', () {
      expect(decodeNoteOps(null), isEmpty);
      expect(decodeNoteOps(''), isEmpty);
      expect(decodeNoteOps('  \n '), isEmpty);
    });
  });

  group('parseNoteBlocks', () {
    test('reads plain text as one paragraph per line', () {
      final blocks = parseNoteBlocks('milk\n\neggs');

      expect(blocks.map((b) => b.text), ['milk', '', 'eggs']);
      expect(blocks.map((b) => b.type), everyElement(BlockType.paragraph));
    });

    test('reads the kind, level and tick of each line', () {
      final blocks = parseNoteBlocks(
        '[{"insert":"Title"},{"insert":"\\n","attributes":{"header":1}},'
        '{"insert":"a"},{"insert":"\\n","attributes":{"list":"checked","indent":1}},'
        '{"insert":"b"},{"insert":"\\n","attributes":{"list":"bullet","indent":9}}]',
      );

      expect(blocks.map((b) => b.type), [
        BlockType.h1,
        BlockType.check,
        BlockType.bullet,
      ]);
      expect(blocks[1].done, isTrue);
      expect(blocks[1].level, 1);
      expect(blocks[2].level, maxListIndent);
    });
  });

  group('orderedMarker', () {
    test('is a number at the top level, a letter one level in and a roman '
        'numeral two levels in, then round again', () {
      expect(orderedMarker(3, 0), '3');
      expect(orderedMarker(3, 1), 'c');
      expect(orderedMarker(3, 2), 'iii');
      expect(orderedMarker(3, 3), '3');
    });

    test('goes on past z and past x', () {
      expect(orderedMarker(26, 1), 'z');
      expect(orderedMarker(27, 1), 'aa');
      expect(orderedMarker(53, 1), 'ba');
      expect(orderedMarker(4, 2), 'iv');
      expect(orderedMarker(14, 2), 'xiv');
      expect(orderedMarker(49, 2), 'xlix');
    });
  });

  group('orderedMarkers', () {
    List<String?> markersOf(List<(BlockType, int)> lines) => orderedMarkers([
      for (final (type, level) in lines) NoteBlock(type: type, level: level),
    ]);

    test('sub-items start over under every item', () {
      expect(
        markersOf([
          (BlockType.bullet, 0),
          (BlockType.ordered, 1),
          (BlockType.ordered, 1),
          (BlockType.check, 0),
          (BlockType.ordered, 1),
          (BlockType.bullet, 1),
          (BlockType.ordered, 1),
        ]),
        [null, 'a.', 'b.', null, 'a.', null, 'b.'],
      );
    });

    test('a list counts on after sub-items of another kind and starts over '
        'after a line outside it', () {
      expect(
        markersOf([
          (BlockType.ordered, 0),
          (BlockType.check, 1),
          (BlockType.ordered, 0),
          (BlockType.paragraph, 0),
          (BlockType.ordered, 0),
        ]),
        ['1.', null, '2.', null, '1.'],
      );
    });

    test('a list goes on past a quote or code between its items', () {
      expect(
        markersOf([
          (BlockType.ordered, 0),
          (BlockType.ordered, 1),
          (BlockType.code, 0),
          (BlockType.ordered, 1),
          (BlockType.quote, 0),
          (BlockType.ordered, 0),
          (BlockType.h2, 0),
          (BlockType.ordered, 0),
        ]),
        ['1.', 'a.', null, 'b.', null, '2.', null, '1.'],
      );
    });
  });

  group('cardLinesOf', () {
    String checklist(List<bool> checked) => [
      for (final (i, isChecked) in checked.indexed)
        '{"insert":"item $i"},{"insert":"\\n","attributes":{"list":"${isChecked ? 'checked' : 'unchecked'}"}}',
    ].join(',');

    test('folds checked items into one count after the unchecked ones', () {
      final lines = cardLinesOf('[${checklist([true, false, true])}]');

      expect(lines.map((l) => l.block?.text), ['item 1', null]);
      expect(lines.last.checkedCount, 2);
      expect(lines.last.isAllChecked, isFalse);
    });

    test('says when every item is checked', () {
      final lines = cardLinesOf('[${checklist([true, true])}]');

      expect(lines.single.checkedCount, 2);
      expect(lines.single.isAllChecked, isTrue);
    });

    test('numbers lines as the note does, past checked items and blank '
        'lines', () {
      final lines = cardLinesOf(
        '[{"insert":"Pack"},{"insert":"\\n","attributes":{"list":"ordered"}},'
        '{"insert":"Socks"},'
        '{"insert":"\\n","attributes":{"list":"checked","indent":1}},'
        '{"insert":"Fly"},{"insert":"\\n","attributes":{"list":"ordered"}},'
        '{"insert":"\\nSwim"},{"insert":"\\n","attributes":{"list":"ordered"}}]',
      );

      expect(lines.map((l) => l.block?.text), ['Pack', null, 'Fly', 'Swim']);
      expect(lines.map((l) => l.marker), ['1.', null, '2.', '1.']);
    });
  });
}
