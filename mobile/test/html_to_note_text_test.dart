import 'package:anchor/features/notes/presentation/editor/html_to_note_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<dynamic> ops(String html) => htmlToNoteText(html).toJson();

  Map<String, dynamic> text(String insert, [Map<String, dynamic>? formats]) => {
    'insert': insert,
    'attributes': ?formats,
  };

  Map<String, dynamic> lineEnd(Map<String, dynamic> kind) => text('\n', kind);

  group('lines', () {
    test('paragraphs stay apart', () {
      expect(ops('<p>one</p><p>two</p><p>three</p>'), [
        text('one\ntwo\nthree\n'),
      ]);
    });

    test('text copied from inside a line has no break at its end', () {
      expect(ops('<span>some <b>bold</b> words</span>'), [
        text('some '),
        text('bold', {'bold': true}),
        text(' words'),
      ]);
    });

    test('text after the last block is left open', () {
      expect(ops('<p>one</p>two'), [text('one\ntwo')]);
    });

    test('a line break element ends the line, also an empty one', () {
      expect(ops('a<br>b<br><br>c'), [text('a\nb\n\nc')]);
    });

    test('a line break at the end of a block adds no line', () {
      expect(ops('<p>one<br></p><p>two</p>'), [text('one\ntwo\n')]);
    });

    test('a block with only a line break is an empty line', () {
      expect(ops('<div>one</div><div><br></div><div>two</div>'), [
        text('one\n\ntwo\n'),
      ]);
    });

    test('a paragraph with only a no-break space is an empty line', () {
      expect(ops('<p>one</p><p>&nbsp;</p><p>two</p>'), [text('one\n\ntwo\n')]);
    });

    test('an empty block adds no line', () {
      expect(ops('<p>one</p><p></p><div> </div><p>two</p>'), [
        text('one\ntwo\n'),
      ]);
    });

    test(
      'empty lines before the first text and after the last are left out',
      () {
        expect(ops('<p><br></p><p>one</p><p><br></p><br>'), [text('one\n')]);
      },
    );

    test('nested blocks make one line each', () {
      expect(
        ops('<div><div>one</div><section><p>two</p>three</section></div>'),
        [text('one\ntwo\nthree\n')],
      );
    });

    test('text before a block inside the same element gets its own line', () {
      expect(ops('<div>intro<p>one</p>outro</div>'), [
        text('intro\none\noutro\n'),
      ]);
    });

    test('a rule between paragraphs only parts them', () {
      expect(ops('one<hr>two'), [text('one\ntwo')]);
    });

    test("Chrome's closing line break is left out", () {
      expect(ops('<p>one</p><br class="Apple-interchange-newline">'), [
        text('one\n'),
      ]);
    });

    test('an element shown as a block ends its line', () {
      expect(
        ops(
          '<span style="display:block">one</span>'
          '<span style="display: flex">two</span>',
        ),
        [text('one\ntwo\n')],
      );
    });
  });

  group('spaces', () {
    test('runs of spaces and line breaks in the HTML are one space', () {
      expect(ops('<p>one \n\t  two\nthree</p>'), [text('one two three\n')]);
    });

    test('none at the start or the end of a line', () {
      expect(ops('<p>  one  </p>\n<p>\n  two\n</p>\n'), [text('one\ntwo\n')]);
    });

    test('a space between two elements is kept once', () {
      expect(ops('<p><b>one</b> <i>two</i></p>'), [
        text('one', {'bold': true}),
        text(' '),
        text('two', {'italic': true}),
        text('\n'),
      ]);
      expect(ops('<p><b>one </b> <i> two</i></p>'), [
        text('one ', {'bold': true}),
        text('two', {'italic': true}),
        text('\n'),
      ]);
    });

    test('a no-break space becomes a plain space and is never dropped', () {
      expect(ops('<p>a&nbsp;b &nbsp;c&nbsp;&nbsp;d</p>'), [
        text('a b  c  d\n'),
      ]);
      expect(ops('<p>&nbsp;&nbsp;in</p>'), [text('  in\n')]);
    });

    test('a space around words copied from inside a line counts', () {
      expect(ops('<span> word </span>'), [text(' word ')]);
    });

    test('line breaks around a copy are how the HTML was laid out', () {
      expect(ops('<html>\n<body>\n<span>word</span>\n</body>\n</html>'), [
        text('word'),
      ]);
    });

    test('text that keeps its spaces keeps them, and its line breaks', () {
      expect(
        ops(
          '<p><span style="white-space:pre;white-space:pre-wrap;">'
          'a  b\tc\nd </span></p>',
        ),
        [text('a  b  c\nd\n')],
      );
      expect(ops('<div style="white-space-collapse: preserve">a  b</div>'), [
        text('a  b\n'),
      ]);
    });

    test('text that keeps only its line breaks', () {
      expect(ops('<div style="white-space: pre-line">a   b\nc</div>'), [
        text('a b\nc\n'),
      ]);
    });

    test('normal spacing inside kept spacing collapses again', () {
      expect(
        ops(
          '<div style="white-space:pre-wrap">a  b'
          '<span style="white-space: normal">c  d</span></div>',
        ),
        [text('a  bc d\n')],
      );
    });

    test('characters with no width are left out', () {
      expect(ops('<p>a\u200bb\ufeffc</p>'), [text('abc\n')]);
    });

    test('emoji and joined characters stay whole', () {
      const family = '\u{1F468}\u200d\u{1F469}\u200d\u{1F467}';
      expect(ops('<p>$family \u{1F600}</p>'), [text('$family \u{1F600}\n')]);
    });

    test('named and numbered characters are read', () {
      expect(ops('<p>Tom &amp; Jerry &lt;3 &#8364;5 &copy;</p>'), [
        text('Tom & Jerry <3 \u20ac5 \u00a9\n'),
      ]);
    });
  });

  group('text formats', () {
    test('each element a browser draws with a format has it', () {
      expect(
        ops(
          '<b>a</b><strong>b</strong>|<i>c</i><em>d</em>|<u>e</u><ins>f</ins>|'
          '<s>g</s><strike>h</strike><del>i</del>|<code>j</code><kbd>k</kbd>',
        ),
        [
          text('ab', {'bold': true}),
          text('|'),
          text('cd', {'italic': true}),
          text('|'),
          text('ef', {'underline': true}),
          text('|'),
          text('ghi', {'strike': true}),
          text('|'),
          text('jk', {'code': true}),
        ],
      );
    });

    test('formats written as styles count', () {
      expect(
        ops(
          '<span style="font-weight: 700">a</span>'
          '<span style="font-weight:bold">b</span>'
          '<span style="FONT-WEIGHT: 600 !important">c</span>|'
          '<span style="font-style:italic">d</span>|'
          '<span style="text-decoration: underline line-through">e</span>|'
          '<span style="text-decoration-line:line-through">f</span>',
        ),
        [
          text('abc', {'bold': true}),
          text('|'),
          text('d', {'italic': true}),
          text('|'),
          text('e', {'underline': true, 'strike': true}),
          text('|'),
          text('f', {'strike': true}),
        ],
      );
    });

    test('a style that turns a format off wins over the element', () {
      expect(
        ops(
          '<b style="font-weight:normal"><span>plain</span>'
          '<span style="font-weight:700">bold</span></b>'
          '<i style="font-style: normal">upright</i>'
          '<span style="font-weight: 400">regular</span>',
        ),
        [
          text('plain'),
          text('bold', {'bold': true}),
          text('uprightregular'),
        ],
      );
    });

    test('formats add up through nested elements', () {
      expect(ops('<b>a<i>b<u>c</u></i></b>'), [
        text('a', {'bold': true}),
        text('b', {'bold': true, 'italic': true}),
        text('c', {'bold': true, 'italic': true, 'underline': true}),
      ]);
    });

    test('a format on a block goes to all its text', () {
      expect(ops('<div style="font-weight:bold"><p>one</p><p>two</p></div>'), [
        text('one', {'bold': true}),
        text('\n'),
        text('two', {'bold': true}),
        text('\n'),
      ]);
    });

    test('colors, sizes, fonts and marks from other apps are left out', () {
      expect(
        ops(
          '<span style="color:#f00;background-color:yellow;font-size:30px;'
          'font-family:Papyrus">loud</span> <font color="red" size="7">old'
          '</font> <mark>marked</mark> <sup>up</sup><sub>down</sub> '
          '<small>small</small>',
        ),
        [text('loud old marked updown small')],
      );
    });

    test("a note's own highlights are kept by name", () {
      expect(
        ops(
          '<mark class="hl" data-hl="green">a</mark>'
          '<mark data-hl="orange">b</mark><span data-hl="pink">c</span>',
        ),
        [
          text('a', {'highlight': 'green'}),
          text('b'),
          text('c', {'highlight': 'pink'}),
        ],
      );
    });
  });

  group('links', () {
    test('a link keeps its address', () {
      expect(ops('<a href="https://example.com/a?b=1#c">site</a>'), [
        text('site', {'link': 'https://example.com/a?b=1#c'}),
      ]);
    });

    test('an address that starts with www gets https', () {
      expect(ops('<a href=" www.example.com ">site</a>'), [
        text('site', {'link': 'https://www.example.com'}),
      ]);
    });

    test('mail and phone links are kept', () {
      expect(
        ops(
          '<a href="mailto:a@example.com">mail</a>'
          '<a href="tel:+123456">call</a>',
        ),
        [
          text('mail', {'link': 'mailto:a@example.com'}),
          text('call', {'link': 'tel:+123456'}),
        ],
      );
    });

    test('a space in an address is written as %20', () {
      expect(
        ops('<a href=" mailto:a@example.com?subject=Two words ">mail</a>'),
        [
          text('mail', {'link': 'mailto:a@example.com?subject=Two%20words'}),
        ],
      );
    });

    test('a link that could run code or read files is only text', () {
      for (final address in [
        'javascript:alert(1)',
        'JaVaScRiPt:alert(1)',
        ' javascript:alert(1)',
        'java\nscript:alert(1)',
        'data:text/html,<script>alert(1)</script>',
        'vbscript:msgbox(1)',
        'content://com.android.contacts/contacts',
        'intent://example.com#Intent;scheme=http;end',
        'blob:https://example.com/1',
      ]) {
        final link = Uri.encodeFull(address).replaceAll('"', '%22');
        expect(ops('<a href="$address">trap</a>'), [
          text('trap'),
        ], reason: address);
        expect(ops('<a href="$link">trap</a>'), [text('trap')], reason: link);
      }
    });

    test('a link to a place on its own page or site is only text', () {
      expect(ops('<a href="#top">up</a> <a href="/about">about</a>'), [
        text('up about'),
      ]);
    });

    test('a link is not also underlined', () {
      expect(
        ops(
          '<a href="https://example.com" style="text-decoration:underline">'
          '<u>site</u></a>',
        ),
        [
          text('site', {'link': 'https://example.com'}),
        ],
      );
    });

    test('a link around formatted words and blocks reaches all of them', () {
      expect(ops('<a href="https://example.com"><p>one <b>two</b></p></a>'), [
        text('one ', {'link': 'https://example.com'}),
        text('two', {'bold': true, 'link': 'https://example.com'}),
        text('\n'),
      ]);
    });
  });

  group('headings', () {
    test('keep their level up to 3', () {
      expect(
        ops('<h1>a</h1><h2>b</h2><h3>c</h3><h4>d</h4><h5>e</h5><h6>f</h6>'),
        [
          text('a'),
          lineEnd({'header': 1}),
          text('b'),
          lineEnd({'header': 2}),
          text('c'),
          lineEnd({'header': 3}),
          text('d'),
          lineEnd({'header': 3}),
          text('e'),
          lineEnd({'header': 3}),
          text('f'),
          lineEnd({'header': 3}),
        ],
      );
    });

    test('are bold already, so bold is left out of them', () {
      expect(
        ops(
          '<h2 style="font-weight:700"><b>Bold</b> '
          '<i>slanted</i></h2>',
        ),
        [
          text('Bold '),
          text('slanted', {'italic': true}),
          lineEnd({'header': 2}),
        ],
      );
    });
  });

  group('lists', () {
    test('bulleted and numbered items', () {
      expect(ops('<ul><li>a</li><li>b</li></ul><ol><li>c</li></ol>'), [
        text('a'),
        lineEnd({'list': 'bullet'}),
        text('b'),
        lineEnd({'list': 'bullet'}),
        text('c'),
        lineEnd({'list': 'ordered'}),
      ]);
    });

    test('a list inside an item is one level deeper', () {
      expect(
        ops(
          '<ul><li>a<ol><li>b<ul><li>c</li></ul></li></ol></li><li>d</li></ul>',
        ),
        [
          text('a'),
          lineEnd({'list': 'bullet'}),
          text('b'),
          lineEnd({'list': 'ordered', 'indent': 1}),
          text('c'),
          lineEnd({'list': 'bullet', 'indent': 2}),
          text('d'),
          lineEnd({'list': 'bullet'}),
        ],
      );
    });

    test('a list right inside a list is one level deeper too', () {
      expect(ops('<ul><li>a</li><ul><li>b</li></ul></ul>'), [
        text('a'),
        lineEnd({'list': 'bullet'}),
        text('b'),
        lineEnd({'list': 'bullet', 'indent': 1}),
      ]);
    });

    test('levels stop at the deepest a note has', () {
      final nested = '${'<ul><li>x' * 6}${'</li></ul>' * 6}';
      expect(
        [
          for (final op in ops(nested))
            if (op['insert'] == '\n') op['attributes']['indent'],
        ],
        [null, 1, 2, 3, 3, 3],
      );
    });

    test('an item with no list around it is a bullet', () {
      expect(ops('<li>a</li>'), [
        text('a'),
        lineEnd({'list': 'bullet'}),
      ]);
    });

    test('the paragraphs of an item are an item each', () {
      expect(ops('<ul><li><p>a</p><p>b</p></li></ul>'), [
        text('a'),
        lineEnd({'list': 'bullet'}),
        text('b'),
        lineEnd({'list': 'bullet'}),
      ]);
    });

    test('items copied from a note on the web keep their kind', () {
      expect(
        ops(
          '<ul><li data-list="checked">a</li><li data-list="unchecked">b'
          '<ul><li data-list="bullet">c</li></ul></li></ul>'
          '<ol><li data-list="ordered">d</li><li data-list="bullet">e</li></ol>',
        ),
        [
          text('a'),
          lineEnd({'list': 'checked'}),
          text('b'),
          lineEnd({'list': 'unchecked'}),
          text('c'),
          lineEnd({'list': 'bullet', 'indent': 1}),
          text('d'),
          lineEnd({'list': 'ordered'}),
          text('e'),
          lineEnd({'list': 'bullet'}),
        ],
      );
    });

    test('an older Quill marks the checklist on the list and the depth on '
        'the item', () {
      expect(
        ops(
          '<ul data-checked="true"><li>a</li></ul>'
          '<ul data-checked="false"><li class="ql-indent-2">b</li></ul>',
        ),
        [
          text('a'),
          lineEnd({'list': 'checked'}),
          text('b'),
          lineEnd({'list': 'unchecked', 'indent': 2}),
        ],
      );
    });

    test('a checkbox before the text makes a checklist item', () {
      expect(
        ops(
          '<ul class="contains-task-list">\n'
          '<li class="task-list-item"><input type="checkbox" checked disabled>'
          ' done</li>\n'
          '<li><p><input type="CHECKBOX"> open</p></li>\n'
          '<li>plain <input type="checkbox" checked> later</li>\n'
          '<li><input type="radio" checked> other</li>\n</ul>',
        ),
        [
          text('done'),
          lineEnd({'list': 'checked'}),
          text('open'),
          lineEnd({'list': 'unchecked'}),
          text('plain later'),
          lineEnd({'list': 'bullet'}),
          text('other'),
          lineEnd({'list': 'bullet'}),
        ],
      );
    });

    test('an item with a checkbox role is a checklist item', () {
      expect(
        ops(
          '<ul><li role="checkbox" aria-checked="true"><p>a</p></li>'
          '<li role="checkbox" aria-checked="false"><p>b</p></li></ul>',
        ),
        [
          text('a'),
          lineEnd({'list': 'checked'}),
          text('b'),
          lineEnd({'list': 'unchecked'}),
        ],
      );
    });

    test("Word's list paragraphs become items", () {
      expect(
        ops(
          '<p class=MsoNormal>Intro<o:p></o:p></p>'
          '<p class=MsoListParagraphCxSpFirst style="text-indent:-18.0pt;'
          'mso-list:l0 level1 lfo1"><![if !supportLists]><span '
          'style="mso-list:Ignore">1.<span style="font:7.0pt">&nbsp;&nbsp; '
          '</span></span><![endif]>First<o:p></o:p></p>'
          '<p class=MsoListParagraphCxSpLast style="mso-list:l0 level2 lfo1">'
          '<span style="font-family:Symbol;mso-list:Ignore">\u00b7<span>'
          '&nbsp;</span></span>Sub<o:p></o:p></p>',
        ),
        [
          text('Intro\nFirst'),
          lineEnd({'list': 'ordered'}),
          text('Sub'),
          lineEnd({'list': 'bullet', 'indent': 1}),
        ],
      );
    });

    test('a Word paragraph taken out of its list is plain', () {
      expect(
        ops(
          '<p class=MsoListBullet style="mso-list:l0 level1 lfo1">In</p>'
          '<p class=MsoListBullet style="text-indent:0cm;mso-list:none">Out</p>',
        ),
        [
          text('In'),
          lineEnd({'list': 'bullet'}),
          text('Out\n'),
        ],
      );
    });
  });

  group('quotes and code', () {
    test('a quote', () {
      expect(ops('<blockquote>a<br>b</blockquote>'), [
        text('a'),
        lineEnd({'blockquote': true}),
        text('b'),
        lineEnd({'blockquote': true}),
      ]);
    });

    test('the innermost kind wins', () {
      expect(
        ops(
          '<blockquote><p>a</p><ul><li>b</li></ul><h2>c</h2></blockquote>'
          '<ul><li><blockquote>d</blockquote></li></ul>',
        ),
        [
          text('a'),
          lineEnd({'blockquote': true}),
          text('b'),
          lineEnd({'list': 'bullet'}),
          text('c'),
          lineEnd({'header': 2}),
          text('d'),
          lineEnd({'blockquote': true}),
        ],
      );
    });

    test('a code block keeps its spaces and lines and has no formats', () {
      expect(
        ops(
          '<pre><code class="language-js">if (a) {\n  <b>run</b>(); '
          '\n\n}\n</code></pre>',
        ),
        [
          text('if (a) {'),
          lineEnd({'code-block': true}),
          text('  run(); '),
          text('\n\n', {'code-block': true}),
          text('}'),
          lineEnd({'code-block': true}),
        ],
      );
    });

    test('a code block copied from a note on the web', () {
      expect(ops('<pre data-language="plain">\na\tb\r\nc\n</pre>'), [
        text('a\tb'),
        lineEnd({'code-block': true}),
        text('c'),
        lineEnd({'code-block': true}),
      ]);
    });

    test('code in a line keeps other formats', () {
      expect(ops('<p>run <b><code>npm i</code></b> now</p>'), [
        text('run '),
        text('npm i', {'bold': true, 'code': true}),
        text(' now\n'),
      ]);
    });
  });

  group('tables', () {
    test('a row is a line with a tab between its cells', () {
      expect(
        ops(
          '<table><thead><tr><th>Name</th><th>Qty</th></tr></thead>'
          '<tbody><tr><td>Tea</td><td></td><td>2</td></tr></tbody></table>',
        ),
        [text('Name\tQty\nTea\t\t2\n')],
      );
    });

    test('the spaces a table is laid out with are not kept', () {
      expect(
        ops(
          '<table>\n <tbody>\n  <tr>\n   <th>Name</th>\n   <th> Qty </th>\n'
          '  </tr>\n  <tr>\n   <td>\n    green tea\n   </td>\n   <td></td>\n'
          '   <td><b>2</b> </td>\n  </tr>\n </tbody>\n</table>',
        ),
        [
          text('Name\tQty\ngreen tea\t\t'),
          text('2', {'bold': true}),
          text('\n'),
        ],
      );
    });

    test('an empty cell at the end leaves no tab', () {
      expect(ops('<table><tr><td>Tea</td><td> </td></tr></table>'), [
        text('Tea\n'),
      ]);
    });

    test('a paragraph in every cell, as Google Docs and Word write it', () {
      expect(
        ops(
          '<table><tr><td><p>Name</p></td><td><p><b>Qty</b></p></td></tr>'
          '<tr><td><p>Tea</p></td><td><p><br></p></td><td><p>2</p></td></tr>'
          '</table>',
        ),
        [
          text('Name\t'),
          text('Qty', {'bold': true}),
          text('\nTea\t\t2\n'),
        ],
      );
    });

    test('there is no tab before the first text, and no line without text', () {
      expect(
        ops(
          '<table><tr><th></th><th>Mon</th><th>Tue</th></tr>'
          '<tr><td></td><td> </td></tr><tr><td>a</td><td>b</td></tr></table>',
        ),
        [text('Mon\tTue\na\tb\n')],
      );
    });

    test('a cell with several lines keeps them', () {
      expect(
        ops(
          '<table><tr><td>a</td><td><p>one</p><p>two</p></td><td>b</td>'
          '<td>c</td></tr><tr><td>one<br>two</td><td></td></tr></table>',
        ),
        [text('a\none\ntwo\nb\tc\none\ntwo\n')],
      );
    });

    test('a list or a heading in a cell keeps its kind', () {
      expect(
        ops(
          '<table><tr><td>a</td><td><ul><li>milk</li></ul></td><td>b</td></tr>'
          '<tr><td><h2>Tea</h2></td><td>c</td></tr></table>',
        ),
        [
          text('a\nmilk'),
          text('\n', {'list': 'bullet'}),
          text('b\nTea'),
          text('\n', {'header': 2}),
          text('c\n'),
        ],
      );
    });

    test('the spaces between cells are not kept in preformatted text', () {
      expect(
        ops(
          '<table style="white-space: pre-wrap">\n<tr>\n<td>a</td>\n'
          '<td>b</td>\n</tr>\n</table>',
        ),
        [text('a\tb\n')],
      );
    });

    test('a table in a quote is quote lines', () {
      expect(
        ops(
          '<blockquote><table><tr><td><p>a</p></td><td>b</td></tr></table>'
          '</blockquote>',
        ),
        [
          text('a\tb'),
          text('\n', {'blockquote': true}),
        ],
      );
    });

    test('a table in a cell keeps its rows', () {
      expect(
        ops(
          '<table><tr><td>x</td><td><table><tr><td>1</td><td>2</td></tr>'
          '<tr><td>3</td><td>4</td></tr></table></td><td>y</td></tr></table>',
        ),
        [text('x\n1\t2\n3\t4\ny\n')],
      );
    });
  });

  group('left out', () {
    test('pictures, scripts, styles and other content with no text', () {
      expect(
        ops(
          '<style>p { color: red }</style><script>alert(1)</script>'
          '<p>a<img src="https://example.com/a.png" alt="alt text">b</p>'
          '<svg><title>t</title><text>drawn</text></svg>'
          '<video src="a.mp4">fallback</video><iframe src="x">frame</iframe>'
          '<select><option>pick</option></select><noscript>off</noscript>'
          '<object data="x">obj</object><canvas>c</canvas><math>x</math>',
        ),
        [text('ab\n')],
      );
    });

    test('a copy with only a picture has no text', () {
      expect(ops('<img src="https://example.com/a.png">'), isEmpty);
      expect(ops('<p><img src="a.png"></p><p><br></p>'), isEmpty);
      expect(ops(''), isEmpty);
      expect(ops('   \n '), isEmpty);
    });

    test('hidden elements', () {
      expect(
        ops(
          '<p>a<span style="display:none">x</span><span hidden>y</span>'
          '<span style="visibility: hidden">z</span>b</p>',
        ),
        [text('ab\n')],
      );
    });

    test('comments and the page head', () {
      expect(
        ops(
          '<html><head><title>Page</title><meta charset="utf-8"></head><body>'
          '<!--StartFragment--><p>a<!-- note --></p><!--EndFragment-->'
          '</body></html>',
        ),
        [text('a\n')],
      );
    });

    test('the small text over East Asian characters', () {
      expect(ops('<ruby>\u6f22<rp>(</rp><rt>kan</rt><rp>)</rp></ruby>\u5b57'), [
        text('\u6f22\u5b57'),
      ]);
    });

    test('attributes that run code change nothing', () {
      expect(
        ops(
          '<p onclick="alert(1)" onmouseover="x()">a'
          '<b onload="y()" style="behavior:url(x.htc)">b</b></p>',
        ),
        [
          text('a'),
          text('b', {'bold': true}),
          text('\n'),
        ],
      );
    });
  });

  group('copies as other apps write them', () {
    test('part of a line from Chrome', () {
      expect(
        ops(
          "<meta charset='utf-8'><span style=\"color: rgb(32, 33, 34); "
          'font-family: sans-serif; font-size: 14px; font-style: normal; '
          'font-weight: 400; letter-spacing: normal; text-align: start; '
          'white-space: normal; background-color: rgb(255, 255, 255); '
          'text-decoration-style: initial; display: inline !important; '
          'float: none;">is a free </span><a href="https://example.org/wiki/x" '
          'style="color: rgb(51, 102, 204); text-decoration: none;">online '
          'encyclopedia</a>',
        ),
        [
          text('is a free '),
          text('online encyclopedia', {'link': 'https://example.org/wiki/x'}),
        ],
      );
    });

    test('a page from Google Docs', () {
      expect(
        ops(
          '<meta charset="utf-8"><b style="font-weight:normal;" '
          'id="docs-internal-guid-1"><h1 dir="ltr" style="line-height:1.38;">'
          '<span style="font-size:20pt;font-weight:400;white-space:pre;'
          'white-space:pre-wrap;">Trip plan</span></h1><p dir="ltr"><span '
          'style="font-weight:700;white-space:pre-wrap;">Bold</span><span '
          'style="font-weight:400;font-style:italic;white-space:pre-wrap;"> '
          'and  slanted</span></p><br /><ul style="margin-top:0;"><li '
          'dir="ltr" style="list-style-type:disc;"><p dir="ltr" '
          'role="presentation"><span style="white-space:pre-wrap;">one</span>'
          '</p></li><ul><li dir="ltr"><p role="presentation"><span>nested'
          '</span></p></li></ul><li role="checkbox" aria-checked="true"><img '
          'aria-roledescription="checked checkbox"><p role="presentation">'
          '<span>done</span></p></li></ul></b>'
          '<br class="Apple-interchange-newline">',
        ),
        [
          text('Trip plan'),
          lineEnd({'header': 1}),
          text('Bold', {'bold': true}),
          text(' and  slanted', {'italic': true}),
          text('\n\none'),
          lineEnd({'list': 'bullet'}),
          text('nested'),
          lineEnd({'list': 'bullet', 'indent': 1}),
          text('done'),
          lineEnd({'list': 'checked'}),
        ],
      );
    });

    test('a mail from Gmail with a quoted reply', () {
      expect(
        ops(
          '<div dir="ltr">Hello,<div><br></div><div>See you  at&nbsp; 5.</div>'
          '</div><br><div class="gmail_quote"><div dir="ltr" '
          'class="gmail_attr">On Monday someone wrote:<br></div><blockquote '
          'class="gmail_quote" style="margin:0 0 0 .8ex"><div>When?</div>'
          '</blockquote></div>',
        ),
        [
          text('Hello,\n\nSee you at  5.\n\nOn Monday someone wrote:\nWhen?'),
          lineEnd({'blockquote': true}),
        ],
      );
    });

    test('a note from Anchor on the web', () {
      expect(
        ops(
          '<span data-anchor-copy=""></span><h2>Plan</h2><ul><li '
          'data-list="checked">done</li><li data-list="unchecked">open</li>'
          '</ul><p>a&nbsp;<strong>b</strong> <mark class="hl" data-hl="blue">'
          'c</mark> <a href="https://example.com" target="_blank" '
          'rel="noopener noreferrer">d</a></p>',
        ),
        [
          text('Plan'),
          lineEnd({'header': 2}),
          text('done'),
          lineEnd({'list': 'checked'}),
          text('open'),
          lineEnd({'list': 'unchecked'}),
          text('a '),
          text('b', {'bold': true}),
          text(' '),
          text('c', {'highlight': 'blue'}),
          text(' '),
          text('d', {'link': 'https://example.com'}),
          text('\n'),
        ],
      );
    });
  });

  group('a copy made in Anchor on the web', () {
    const mark = '<span data-anchor-copy=""></span>';

    test('keeps empty lines, tabs, spaces at the end and bold headings', () {
      expect(
        ops(
          '$mark<p></p><h1></h1><p>a\tb&nbsp;&nbsp;</p>'
          '<h2>c<strong>d</strong></h2><p></p>',
        ),
        [
          text('\n'),
          lineEnd({'header': 1}),
          text('a\tb  \nc'),
          text('d', {'bold': true}),
          lineEnd({'header': 2}),
          text('\n'),
        ],
      );
    });

    test('keeps an address as the note had it', () {
      expect(ops('$mark<a href="example.com">a</a>'), [
        text('a', {'link': 'example.com'}),
      ]);
      expect(ops('$mark<a href="javascript:a">a</a>'), [text('a')]);
    });

    test('tells an empty item from the items around a deeper one', () {
      const inner = '<ul><li>a</li></ul>';
      expect(ops('$mark<ul><li><br>$inner</li></ul>'), [
        lineEnd({'list': 'bullet'}),
        text('a'),
        lineEnd({'list': 'bullet', 'indent': 1}),
      ]);
      expect(ops('$mark<ul><li>$inner</li></ul>'), [
        text('a'),
        lineEnd({'list': 'bullet', 'indent': 1}),
      ]);
    });
  });

  group('HTML that is broken or made to break things', () {
    test('tags left open or closed in the wrong order still read', () {
      expect(ops('<p>one<b>two<p>three</i></p>'), [
        text('one'),
        text('two', {'bold': true}),
        text('\n'),
        text('three', {'bold': true}),
        text('\n'),
      ]);
    });

    test('thousands of nested elements are read without a crash', () {
      const depth = 5000;
      final nested = '${'<div><span>' * depth}deep${'</span></div>' * depth}';
      expect(ops(nested), [text('deep\n')]);
    });

    test('a very long copy is read in good time', () {
      final long = '<p>${'word <b>bold</b> ' * 30}</p>' * 2000;
      final watch = Stopwatch()..start();
      final read = htmlToNoteText(long);
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      final length = read.toList().fold(0, (sum, op) => sum + op.length!);
      expect(length, 2000 * (30 * 10));
    });
  });
}
