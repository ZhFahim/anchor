import 'package:anchor/features/notes/presentation/editor/editor_paste.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> text(String insert, [Map<String, dynamic>? formats]) => {
    'insert': insert,
    'attributes': ?formats,
  };

  Map<String, dynamic> lineEnd(Map<String, dynamic> kind) => text('\n', kind);

  QuillController noteWith(
    List<Map<String, dynamic>> ops, {
    required int at,
    int? to,
  }) {
    final controller = QuillController(
      document: Document.fromJson(ops),
      selection: TextSelection(baseOffset: at, extentOffset: to ?? at),
    );
    addTearDown(controller.dispose);
    return controller;
  }

  List<dynamic> opsOf(QuillController note) => note.document.toDelta().toJson();

  const paragraphs = '<p>one</p><p>two</p>';
  const items = '<ul><li>one</li><li>two</li></ul>';
  const bullet = {'list': 'bullet'};

  group('text copied from inside a line', () {
    test('joins the line at the caret with its formats', () {
      final note = noteWith([text('hello\n')], at: 2);

      expect(note.pasteHtml('<b>X</b> y'), isTrue);

      expect(opsOf(note), [
        text('he'),
        text('X', {'bold': true}),
        text(' yllo\n'),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 5));
    });

    test('takes the place of the selected words', () {
      final note = noteWith([text('hello there\n')], at: 2, to: 8);

      expect(note.pasteHtml('<i>X</i>'), isTrue);

      expect(opsOf(note), [
        text('he'),
        text('X', {'italic': true}),
        text('ere\n'),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 3));
    });

    test('does not take the formats around the caret', () {
      final note = noteWith([
        text('bold', {'bold': true, 'link': 'https://example.com'}),
        text('\n'),
      ], at: 2);

      expect(note.pasteHtml('<span>X</span>'), isTrue);

      expect(opsOf(note), [
        text('bo', {'bold': true, 'link': 'https://example.com'}),
        text('X'),
        text('ld', {'bold': true, 'link': 'https://example.com'}),
        text('\n'),
      ]);
    });
  });

  group('one pasted line', () {
    test('a paragraph does not split the line it lands in', () {
      final note = noteWith([text('hello\n')], at: 2);

      expect(note.pasteHtml('<p>one</p>'), isTrue);

      expect(opsOf(note), [text('heonello\n')]);
      expect(note.selection, const TextSelection.collapsed(offset: 5));
    });

    test('a heading makes an empty line a heading', () {
      final note = noteWith([text('a\n\nb\n')], at: 2);

      expect(note.pasteHtml('<h2>Big</h2>'), isTrue);

      expect(opsOf(note), [
        text('a\nBig'),
        lineEnd({'header': 2}),
        text('b\n'),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 5));
    });

    test('a heading at the end of a line of text joins it as text', () {
      final note = noteWith([text('abc\n')], at: 3);

      expect(note.pasteHtml('<h2>Big</h2>'), isTrue);

      expect(opsOf(note), [text('abcBig\n')]);
      expect(note.selection, const TextSelection.collapsed(offset: 6));
    });

    test('a heading inside a plain line ends the line as a heading', () {
      final note = noteWith([text('abcd\n')], at: 2);

      expect(note.pasteHtml('<h2>Big</h2>'), isTrue);

      expect(opsOf(note), [
        text('abBig'),
        lineEnd({'header': 2}),
        text('cd\n'),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 6));
    });

    test('an item makes an empty item of another kind its own kind', () {
      final note = noteWith([
        lineEnd({'list': 'unchecked'}),
      ], at: 0);

      expect(note.pasteHtml('<ol><li>one</li></ol>'), isTrue);

      expect(opsOf(note), [
        text('one'),
        lineEnd({'list': 'ordered'}),
      ]);
    });
  });

  group('pasted paragraphs', () {
    test('inside a plain line split it', () {
      final note = noteWith([text('abcd\n')], at: 2);

      expect(note.pasteHtml(paragraphs), isTrue);

      expect(opsOf(note), [text('abone\ntwocd\n')]);
      expect(note.selection, const TextSelection.collapsed(offset: 9));
    });

    test('at the end of the note', () {
      final note = noteWith([text('abc\n')], at: 3);

      expect(note.pasteHtml(paragraphs), isTrue);

      expect(opsOf(note), [text('abcone\ntwo\n')]);
      expect(note.selection, const TextSelection.collapsed(offset: 10));
    });

    test('in an empty note', () {
      final note = noteWith([text('\n')], at: 0);

      expect(note.pasteHtml(paragraphs), isTrue);

      expect(opsOf(note), [text('one\ntwo\n')]);
      expect(note.selection, const TextSelection.collapsed(offset: 7));
    });

    test('in a list item become items of its kind and depth', () {
      final note = noteWith([
        text('item'),
        lineEnd({'list': 'ordered', 'indent': 1}),
      ], at: 2);

      expect(note.pasteHtml('<p>one</p><p>two</p><p>three</p>'), isTrue);

      expect(opsOf(note), [
        text('itone'),
        lineEnd({'list': 'ordered', 'indent': 1}),
        text('two'),
        lineEnd({'list': 'ordered', 'indent': 1}),
        text('threeem'),
        lineEnd({'list': 'ordered', 'indent': 1}),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 15));
    });

    test('in a checked item become open items after it', () {
      final note = noteWith([
        text('task'),
        lineEnd({'list': 'checked', 'indent': 1}),
      ], at: 4);

      expect(note.pasteHtml('<p>one</p><p>two</p><p>three</p>'), isTrue);

      expect(opsOf(note), [
        text('taskone'),
        lineEnd({'list': 'checked', 'indent': 1}),
        text('two'),
        lineEnd({'list': 'unchecked', 'indent': 1}),
        text('three'),
        lineEnd({'list': 'unchecked', 'indent': 1}),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 17));
    });

    test('in a heading leave only its first part a heading', () {
      final note = noteWith([
        text('Title'),
        lineEnd({'header': 1}),
      ], at: 2);

      expect(note.pasteHtml(paragraphs), isTrue);

      expect(opsOf(note), [
        text('Tione'),
        lineEnd({'header': 1}),
        text('twotle\n'),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 9));
    });

    test('in a quote stay in the quote', () {
      final note = noteWith([
        text('q'),
        lineEnd({'blockquote': true}),
      ], at: 1);

      expect(note.pasteHtml(paragraphs), isTrue);

      expect(opsOf(note), [
        text('qone'),
        lineEnd({'blockquote': true}),
        text('two'),
        lineEnd({'blockquote': true}),
      ]);
    });

    test('before the text of a line keep that line as it is', () {
      final note = noteWith([
        text('Title'),
        lineEnd({'header': 1}),
      ], at: 0);

      expect(note.pasteHtml('<h2>Big</h2><p>more</p>'), isTrue);

      expect(opsOf(note), [
        text('Big'),
        lineEnd({'header': 2}),
        text('moreTitle'),
        lineEnd({'header': 1}),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 8));
    });
  });

  group('pasted lines with a kind of their own', () {
    test('keep it in a plain note, with no empty line after them', () {
      final note = noteWith([text('\n')], at: 0);

      expect(note.pasteHtml(items), isTrue);

      expect(opsOf(note), [
        text('one'),
        lineEnd(bullet),
        text('two'),
        lineEnd(bullet),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 7));
    });

    test('keep checked and open items as they were', () {
      final note = noteWith([text('\n')], at: 0);

      expect(
        note.pasteHtml(
          '<ul><li data-list="checked">a</li><li data-list="unchecked">b'
          '</li></ul>',
        ),
        isTrue,
      );

      expect(opsOf(note), [
        text('a'),
        lineEnd({'list': 'checked'}),
        text('b'),
        lineEnd({'list': 'unchecked'}),
      ]);
    });

    test('the first joins a list item it lands in, the others keep theirs', () {
      final note = noteWith([
        text('task'),
        lineEnd({'list': 'unchecked'}),
      ], at: 2);

      expect(note.pasteHtml(items), isTrue);

      expect(opsOf(note), [
        text('taone'),
        lineEnd({'list': 'unchecked'}),
        text('two'),
        lineEnd(bullet),
        text('sk'),
        lineEnd({'list': 'unchecked'}),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 10));
    });

    test('at the end of a plain line make that line an item too', () {
      final note = noteWith([text('abc\nnext\n')], at: 3);

      expect(note.pasteHtml(items), isTrue);

      expect(opsOf(note), [
        text('abcone'),
        lineEnd(bullet),
        text('two'),
        lineEnd(bullet),
        text('next\n'),
      ]);
    });

    test('a heading, a paragraph and a list land as they are', () {
      final note = noteWith([text('\n')], at: 0);

      expect(
        note.pasteHtml('<h1>Big</h1><p>text</p><ol><li>one</li></ol>'),
        isTrue,
      );

      expect(opsOf(note), [
        text('Big'),
        lineEnd({'header': 1}),
        text('text\none'),
        lineEnd({'list': 'ordered'}),
      ]);
    });
  });

  group('over a selection', () {
    test('across two lines the rest of the last line joins the first', () {
      final note = noteWith(
        [
          text('Head'),
          lineEnd({'header': 1}),
          text('item'),
          lineEnd(bullet),
        ],
        at: 2,
        to: 7,
      );

      expect(note.pasteHtml('<span>X</span>'), isTrue);

      expect(opsOf(note), [
        text('HeXem'),
        lineEnd({'header': 1}),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 3));
    });

    test('of the whole note keeps the kind of its first line', () {
      final note = noteWith(
        [
          text('Head'),
          lineEnd({'header': 1}),
          text('item'),
          lineEnd(bullet),
        ],
        at: 0,
        to: 9,
      );

      expect(note.pasteHtml(paragraphs), isTrue);

      expect(opsOf(note), [
        text('one'),
        lineEnd({'header': 1}),
        text('two\n'),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 7));
    });
  });

  group('a copy from Anchor on the web', () {
    const mark = '<span data-anchor-copy=""></span>';

    test('of part of an item joins the line at the caret', () {
      final note = noteWith([text('abcd\n')], at: 2);

      expect(
        note.pasteHtml(
          '$mark<ul><li data-list="bullet">part</li></ul>',
          plainText: 'part',
        ),
        isTrue,
      );

      expect(opsOf(note), [text('abpartcd\n')]);
      expect(note.selection, const TextSelection.collapsed(offset: 6));
    });

    test('of part of an item makes an empty line an item', () {
      final note = noteWith([text('\n')], at: 0);

      expect(
        note.pasteHtml(
          '$mark<ul><li data-list="bullet">part</li></ul>',
          plainText: 'part',
        ),
        isTrue,
      );

      expect(opsOf(note), [text('part'), lineEnd(bullet)]);
    });

    test('of whole lines keeps the last one whole', () {
      final note = noteWith([text('abcd\n')], at: 2);

      expect(
        note.pasteHtml('$mark$paragraphs', plainText: 'one\ntwo\n'),
        isTrue,
      );

      expect(opsOf(note), [text('abone\ntwo\ncd\n')]);
      expect(note.selection, const TextSelection.collapsed(offset: 10));
    });
  });

  group('nothing is put in', () {
    test('in a code block, which takes plain text', () {
      final ops = [
        text('code'),
        lineEnd({'code-block': true}),
      ];
      final note = noteWith(ops, at: 2);

      expect(note.pasteHtml('<b>X</b>'), isFalse);

      expect(opsOf(note), ops);
      expect(note.selection, const TextSelection.collapsed(offset: 2));
    });

    test('when the copy has no text', () {
      final note = noteWith([text('hello\n')], at: 2, to: 4);

      expect(note.pasteHtml('<img src="https://example.com/a.png">'), isFalse);

      expect(opsOf(note), [text('hello\n')]);
      expect(
        note.selection,
        const TextSelection(baseOffset: 2, extentOffset: 4),
      );
    });
  });

  test('one Undo takes the paste back', () {
    final ops = [
      text('Title'),
      lineEnd({'header': 1}),
      text('item'),
      lineEnd({'list': 'checked'}),
    ];
    final note = noteWith(ops, at: 2, to: 8);

    expect(note.pasteHtml('$paragraphs$items'), isTrue);
    note.undo();

    expect(opsOf(note), ops);
    expect(note.hasUndo, isFalse);
  });

  group('code pasted after formatted text', () {
    test('takes the formats off what joins its first line', () {
      final note = noteWith([
        text('Loud', {'bold': true}),
        text('\n'),
      ], at: 4);

      expect(note.pasteHtml('<pre>a\nb</pre>'), isTrue);

      expect(opsOf(note), [
        text('Louda'),
        lineEnd({'code-block': true}),
        text('b'),
        lineEnd({'code-block': true}),
      ]);
    });
  });

  group('plain text', () {
    test('of several lines goes on as open items after a checked one', () {
      final note = noteWith([
        text('done'),
        lineEnd({'list': 'checked'}),
      ], at: 4);

      expect(note.pasteText(' one\ntwo\nthree', 4, 4), isTrue);

      expect(opsOf(note), [
        text('done one'),
        lineEnd({'list': 'checked'}),
        text('two'),
        lineEnd({'list': 'unchecked'}),
        text('three'),
        lineEnd({'list': 'unchecked'}),
      ]);
      expect(note.selection, const TextSelection.collapsed(offset: 18));
    });

    test('of several lines keeps the formats at the caret', () {
      final note = noteWith([
        text('Loud', {'bold': true}),
        text('\n'),
      ], at: 4);

      note.pasteText('one\ntwo', 4, 4);

      expect(opsOf(note), [
        text('Loudone', {'bold': true}),
        text('\n'),
        text('two', {'bold': true}),
        text('\n'),
      ]);
    });

    test('goes on in a highlight', () {
      final note = noteWith([
        text('green', {'highlight': 'green'}),
        text('\n'),
      ], at: 2);

      note.pasteText('one\ntwo', 2, 2);

      expect(opsOf(note), [
        text('grone', {'highlight': 'green'}),
        text('\n'),
        text('twoeen', {'highlight': 'green'}),
        text('\n'),
      ]);
    });

    test('takes the formats of the words it replaces', () {
      final note = noteWith(
        [
          text('a '),
          text('big', {'bold': true}),
          text(' word\n'),
        ],
        at: 2,
        to: 5,
      );

      note.pasteText('small', 2, 5);

      expect(opsOf(note), [
        text('a '),
        text('small', {'bold': true}),
        text(' word\n'),
      ]);
    });

    test('joins a link only inside it', () {
      const link = {'link': 'https://example.com'};
      final inside = noteWith([text('page', link), text('\n')], at: 2);
      final after = noteWith([text('page', link), text('\n')], at: 4);

      inside.pasteText('X', 2, 2);
      after.pasteText('X', 4, 4);

      expect(opsOf(inside), [text('paXge', link), text('\n')]);
      expect(opsOf(after), [text('page', link), text('X\n')]);
    });

    test('has the line breaks a note has', () {
      final note = noteWith([text('\n')], at: 0);

      note.pasteText('one\r\ntwo\rthree', 0, 0);

      expect(opsOf(note), [text('one\ntwo\nthree\n')]);
    });

    test('is code in a code block', () {
      final note = noteWith([
        text('a'),
        lineEnd({'code-block': true}),
      ], at: 1);

      note.pasteText('b\n  c', 1, 1);

      expect(opsOf(note), [
        text('ab'),
        lineEnd({'code-block': true}),
        text('  c'),
        lineEnd({'code-block': true}),
      ]);
    });
  });
}
