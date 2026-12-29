import 'package:anchor/features/notes/presentation/editor/plain_insert_rule.dart';
import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

Delta typeInto(
  List<Map<String, dynamic>> ops,
  int at,
  List<String> typed, {
  required bool isPlain,
  int replacing = 0,
}) {
  final document = Document.fromJson(ops)
    ..setCustomRules(isPlain ? const [PlainInsertRule()] : const []);
  var offset = at;
  for (final (index, text) in typed.indexed) {
    document.replace(offset, index == 0 ? replacing : 0, text);
    offset += text.length;
  }
  return document.toDelta();
}

const _bold = {'bold': true};
const _italic = {'italic': true};
const _code = {'code': true};
const _link = {'link': 'https://example.com'};

void main() {
  tearDown(() => Document().setCustomRules(const []));

  final cases = <String, (List<Map<String, dynamic>>, int, List<String>, int)>{
    'inside bold words': (
      [
        {'insert': 'bold', 'attributes': _bold},
        {'insert': '\n'},
      ],
      2,
      ['x', 'y', ' '],
      0,
    ),
    'at the end of bold words': (
      [
        {'insert': 'bold', 'attributes': _bold},
        {'insert': ' plain\n'},
      ],
      4,
      ['e', 'r'],
      0,
    ),
    'inside italic words': (
      [
        {'insert': 'soft', 'attributes': _italic},
        {'insert': '\n'},
      ],
      1,
      ['a'],
      0,
    ),
    'inside a link': (
      [
        {'insert': 'site', 'attributes': _link},
        {'insert': '\n'},
      ],
      2,
      ['x'],
      0,
    ),
    'right after a link': (
      [
        {'insert': 'site', 'attributes': _link},
        {'insert': ' end\n'},
      ],
      4,
      ['s', ' '],
      0,
    ),
    'inside inline code': (
      [
        {'insert': 'a()', 'attributes': _code},
        {'insert': '\n'},
      ],
      2,
      ['b'],
      0,
    ),
    'at the start of a line': (
      [
        {'insert': 'one\n'},
        {'insert': 'two', 'attributes': _bold},
        {'insert': '\n'},
      ],
      4,
      ['a', ' '],
      0,
    ),
    'at the end of a heading, then Enter': (
      [
        {'insert': 'Plan'},
        {
          'insert': '\n',
          'attributes': {'header': 1},
        },
      ],
      4,
      ['s', '\n', 'x'],
      0,
    ),
    'Enter in the middle of a heading': (
      [
        {'insert': 'Plan'},
        {
          'insert': '\n',
          'attributes': {'header': 2},
        },
      ],
      2,
      ['\n'],
      0,
    ),
    'Enter on a bullet': (
      [
        {'insert': 'milk'},
        {
          'insert': '\n',
          'attributes': {'list': 'bullet'},
        },
      ],
      4,
      ['\n', 'e', 'g', 'g', 's'],
      0,
    ),
    'Enter on an empty bullet leaves the list': (
      [
        {'insert': 'milk'},
        {
          'insert': '\n\n',
          'attributes': {'list': 'bullet'},
        },
      ],
      5,
      ['\n'],
      0,
    ),
    'Enter on a checked item': (
      [
        {'insert': 'done'},
        {
          'insert': '\n',
          'attributes': {'list': 'checked'},
        },
      ],
      4,
      ['\n', 'n'],
      0,
    ),
    'Enter on an indented checklist item': (
      [
        {'insert': 'top'},
        {
          'insert': '\n',
          'attributes': {'list': 'unchecked'},
        },
        {'insert': 'sub'},
        {
          'insert': '\n',
          'attributes': {'list': 'unchecked', 'indent': 1},
        },
      ],
      7,
      ['\n', 'x'],
      0,
    ),
    'typing in a code block, then Enter': (
      [
        {'insert': 'let a'},
        {
          'insert': '\n',
          'attributes': {'code-block': true},
        },
      ],
      5,
      [' ', '=', '\n', 'b'],
      0,
    ),
    'Enter in a quote': (
      [
        {'insert': 'said'},
        {
          'insert': '\n',
          'attributes': {'blockquote': true},
        },
      ],
      4,
      ['\n', 'x'],
      0,
    ),
    'lines pasted into a list': (
      [
        {'insert': 'milk'},
        {
          'insert': '\n',
          'attributes': {'list': 'bullet'},
        },
      ],
      4,
      ['\neggs\nbread'],
      0,
    ),
    'lines pasted into a heading': (
      [
        {'insert': 'Plan'},
        {
          'insert': '\n',
          'attributes': {'header': 1},
        },
      ],
      2,
      ['a\nb'],
      0,
    ),
    'a word the keyboard corrects': (
      [
        {'insert': 'teh', 'attributes': _bold},
        {'insert': '\n'},
      ],
      1,
      ['he '],
      2,
    ),
  };

  group('typing keeps every style the way Quill does', () {
    for (final MapEntry(key: name, value: (ops, at, typed, replacing))
        in cases.entries) {
      test(name, () {
        expect(
          typeInto(ops, at, typed, isPlain: true, replacing: replacing),
          typeInto(ops, at, typed, isPlain: false, replacing: replacing),
        );
      });
    }
  });

  group('typing in and next to a highlight', () {
    const green = {'highlight': 'green'};
    const between = [
      {'insert': 'one '},
      {'insert': 'two', 'attributes': green},
      {'insert': ' three\n'},
    ];
    const alone = [
      {'insert': 'two', 'attributes': green},
      {'insert': '\n'},
    ];
    for (final (name, ops, at, replacing, typed, highlighted) in [
      ('goes on inside it', between, 5, 0, ['X', 'Y'], 'tXYwo'),
      ('goes on at its end', between, 7, 0, ['X', ' '], 'twoX '),
      ('stays plain before it', between, 4, 0, ['X'], 'two'),
      ('goes on over a part of it', between, 5, 1, ['X'], 'tXo'),
      ('goes on over all of it', between, 4, 3, ['X'], 'X'),
      ('stays plain over the word before it', between, 0, 3, ['X'], 'two'),
      ('ends with Enter', between, 7, 0, ['\n', 'X'], 'two'),
      ('goes on at the start of its line', alone, 0, 0, ['X'], 'Xtwo'),
      ('ends with Enter on its own line', alone, 3, 0, ['\n', 'X'], 'two'),
    ]) {
      test(name, () {
        final result = typeInto(
          ops,
          at,
          typed,
          isPlain: true,
          replacing: replacing,
        );
        expect(
          [
            for (final op in result.toList())
              if (op.attributes?['highlight'] == 'green') op.data,
          ],
          [highlighted],
        );
      });
    }

    test('leaves a highlight without a name alone', () {
      final result = typeInto(
        [
          {
            'insert': 'two',
            'attributes': {'highlight': true},
          },
          {'insert': '\n'},
        ],
        2,
        ['X'],
        isPlain: true,
      );
      expect(result.toJson()[1], {'insert': 'X'});
    });

    test('keeps its other styles, and no link after a link', () {
      const attributes = {'highlight': 'pink', 'bold': true};
      final result = typeInto(
        [
          {
            'insert': 'site',
            'attributes': {...attributes, ..._link},
          },
          {'insert': '\n'},
        ],
        4,
        ['s'],
        isPlain: true,
      );
      expect(result.toJson(), [
        {
          'insert': 'site',
          'attributes': {...attributes, ..._link},
        },
        {'insert': 's', 'attributes': attributes},
        {'insert': '\n'},
      ]);
    });
  });

  group('Enter that corrects a word', () {
    const heading = {'header': 2};
    const item = {'list': 'checked'};
    const quote = {'blockquote': true};
    for (final (name, text, styles, line, at) in [
      ('at the end of a heading', 'to recieve', null, heading, 10),
      ('in the middle of a heading', 'to recieve it', null, heading, 10),
      ('in bold words', 'to recieve', _bold, null, 10),
      ('in a highlight', 'to recieve', {'highlight': 'green'}, null, 10),
      ('in a bold list item', 'to recieve', _bold, item, 10),
      ('in the middle of a quote', 'to recieve it', _italic, quote, 10),
      ('in a plain line', 'to recieve', null, null, 10),
    ]) {
      test('$name is the correction, then Enter', () {
        List<Map<String, dynamic>> note(String words) => [
          {'insert': words, 'attributes': ?styles},
          {'insert': '\n', 'attributes': ?line},
          {'insert': 'next\n'},
        ];

        expect(
          typeInto(note(text), 6, ['eive\n'], isPlain: true, replacing: 4),
          typeInto(note(text.replaceFirst('recieve', 'receive')), at, [
            '\n',
          ], isPlain: true),
        );
      });
    }

    test('that only adds letters does the same', () {
      const ops = [
        {'insert': 'becaus', 'attributes': _bold},
        {'insert': '\n', 'attributes': heading},
      ];
      expect(typeInto(ops, 6, ['e\n'], isPlain: true).toJson(), [
        {'insert': 'because', 'attributes': _bold},
        {'insert': '\n', 'attributes': heading},
        {'insert': '\n'},
      ]);
    });

    test('a word and Enter in an empty list item adds the next item', () {
      const ops = [
        {'insert': 'one'},
        {'insert': '\n\n', 'attributes': item},
      ];
      expect(typeInto(ops, 4, ['two\n'], isPlain: true).toJson(), [
        {'insert': 'one'},
        {'insert': '\n', 'attributes': item},
        {'insert': 'two'},
        {'insert': '\n\n', 'attributes': item},
      ]);
    });
  });

  group('Enter on an empty list item', () {
    Map<String, dynamic> line(
      String text, [
      Map<String, dynamic>? attributes,
    ]) => {'insert': '$text\n', 'attributes': ?attributes};

    List<dynamic> afterEnter(List<Map<String, dynamic>> ops, int at) =>
        typeInto(ops, at, ['\n'], isPlain: true).toJson();

    List<dynamic> deltaOf(List<Map<String, dynamic>> ops) =>
        Document.fromJson(ops).toDelta().toJson();

    const item = {'list': 'unchecked'};
    const subItem = {'list': 'unchecked', 'indent': 1};
    const deepItem = {'list': 'bullet', 'indent': 2};

    test('in the middle of a list leaves the list', () {
      expect(
        afterEnter([line('task', item), line('', item), line('next', item)], 5),
        deltaOf([line('task', item), line(''), line('next', item)]),
      );
    });

    test('at the end of a list leaves the list', () {
      expect(
        afterEnter([line('task', item), line('', item)], 5),
        deltaOf([line('task', item), line('')]),
      );
    });

    test('one level in moves out a level and stays an item', () {
      expect(
        afterEnter([line('task', item), line('', subItem)], 5),
        deltaOf([line('task', item), line('', item)]),
      );
      expect(
        afterEnter([
          line('task', item),
          line('', subItem),
          line('next', item),
        ], 5),
        deltaOf([line('task', item), line('', item), line('next', item)]),
      );
    });

    test('two levels in moves out one level at a time', () {
      const bullet = {'list': 'bullet'};
      const subBullet = {'list': 'bullet', 'indent': 1};
      final ops = [line('one', bullet), line('', deepItem)];

      final once = typeInto(ops, 4, ['\n'], isPlain: true);
      expect(
        once.toJson(),
        deltaOf([line('one', bullet), line('', subBullet)]),
      );

      final document = Document.fromDelta(once)
        ..setCustomRules(const [PlainInsertRule()])
        ..replace(4, 0, '\n')
        ..replace(4, 0, '\n');
      expect(
        document.toDelta().toJson(),
        deltaOf([line('one', bullet), line('')]),
      );
    });

    test('with words in it adds the next item as before', () {
      expect(
        afterEnter([line('task', item), line('next', item)], 4),
        deltaOf([line('task', item), line('', item), line('next', item)]),
      );
    });

    test('leaves an empty quote line to Quill', () {
      const quote = {'blockquote': true};
      final ops = [line('said', quote), line('', quote)];

      expect(
        afterEnter(ops, 5),
        typeInto(ops, 5, ['\n'], isPlain: false).toJson(),
      );
    });
  });

  test('text typed in an empty line takes no style from the lines above', () {
    final ops = [
      {'insert': 'bold', 'attributes': _bold},
      {'insert': '\n\nnext\n'},
    ];

    expect(typeInto(ops, 5, ['a', 'b'], isPlain: false).toJson(), [
      {'insert': 'bold', 'attributes': _bold},
      {'insert': '\n'},
      {'insert': 'ab', 'attributes': _bold},
      {'insert': '\nnext\n'},
    ]);
    expect(typeInto(ops, 5, ['a', 'b'], isPlain: true).toJson(), [
      {'insert': 'bold', 'attributes': _bold},
      {'insert': '\nab\nnext\n'},
    ]);
  });

  group('never links as you type', () {
    bool hasLink(Delta delta) =>
        delta.toList().any((op) => op.attributes?['link'] != null);

    test('an address typed letter by letter, then a space', () {
      final typed = 'see https://example.com/a. '.split('');
      final ops = [
        {'insert': '\n'},
      ];

      expect(hasLink(typeInto(ops, 0, typed, isPlain: false)), isTrue);
      final plain = typeInto(ops, 0, typed, isPlain: true);
      expect(hasLink(plain), isFalse);
      expect(plain.toList().single.data, 'see https://example.com/a. \n');
    });

    test('an address inside pasted words', () {
      final ops = [
        {'insert': '\n'},
      ];
      const pasted = ['go to http://example.com now'];

      expect(hasLink(typeInto(ops, 0, pasted, isPlain: false)), isTrue);
      expect(hasLink(typeInto(ops, 0, pasted, isPlain: true)), isFalse);
    });

    test('an address on pasted lines', () {
      final ops = [
        {'insert': 'a'},
        {
          'insert': '\n',
          'attributes': {'list': 'bullet'},
        },
      ];

      final plain = typeInto(ops, 1, ['\nhttp://example.com'], isPlain: true);

      expect(hasLink(plain), isFalse);
      expect(
        plain.toList().map((op) => op.data).join(),
        'a\nhttp://example.com\n',
      );
    });
  });

  test('leaves embeds to Quill', () {
    expect(
      const PlainInsertRule().apply(
        Document(),
        0,
        data: const BlockEmbed('image', 'x.png').toJson(),
      ),
      isNull,
    );
  });
}
