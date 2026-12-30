import 'dart:convert';

/// Lists go four levels deep.
const int maxListIndent = 3;

bool isChecklistValue(Object? list) => list == 'checked' || list == 'unchecked';

enum BlockType {
  paragraph,
  h1,
  h2,
  h3,
  quote,
  code,
  bullet,
  ordered,
  check;

  bool get isList => this == bullet || this == ordered || this == check;
}

class InlineRun {
  const InlineRun(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.underline = false,
    this.strike = false,
    this.code = false,
    this.link,
    this.highlight,
  });

  final String text;
  final bool bold;
  final bool italic;
  final bool underline;
  final bool strike;
  final bool code;
  final String? link;

  /// A highlight's name, such as "yellow". Notes store the name, never a color.
  final String? highlight;
}

class NoteBlock {
  const NoteBlock({
    required this.type,
    this.level = 0,
    this.done = false,
    this.runs = const [],
  });

  final BlockType type;

  /// List depth, 0 to [maxListIndent].
  final int level;

  final bool done;
  final List<InlineRun> runs;

  String get text => runs.map((r) => r.text).join();

  bool get isList => type.isList;

  bool get isEmpty => text.trim().isEmpty;
}

List<dynamic> decodeNoteOps(String? content) {
  if (content == null || content.trim().isEmpty) return const [];
  try {
    final decoded = jsonDecode(content);
    if (decoded is List) return decoded;
    if (decoded is Map && decoded['ops'] is List) return decoded['ops'] as List;
  } catch (_) {}
  return [
    {'insert': '$content\n'},
  ];
}

/// Pictures and other embeds are skipped.
List<NoteBlock> parseNoteBlocks(String? content) {
  final ops = decodeNoteOps(content);
  final blocks = <NoteBlock>[];
  var runs = <InlineRun>[];
  for (final op in ops) {
    if (op is! Map) continue;
    final insert = op['insert'];
    final attrs =
        (op['attributes'] as Map?)?.cast<String, dynamic>() ?? const {};
    if (insert is! String) continue;
    final parts = insert.split('\n');
    for (var i = 0; i < parts.length; i++) {
      final piece = parts[i];
      if (piece.isNotEmpty) runs.add(_run(piece, attrs));
      if (i < parts.length - 1) {
        blocks.add(_block(runs, attrs));
        runs = <InlineRun>[];
      }
    }
  }
  if (runs.isNotEmpty) blocks.add(_block(runs, const {}));
  return blocks;
}

InlineRun _run(String text, Map<String, dynamic> attributes) => InlineRun(
  text,
  bold: attributes['bold'] == true,
  italic: attributes['italic'] == true,
  underline: attributes['underline'] == true,
  strike: attributes['strike'] == true,
  code: attributes['code'] == true,
  link: attributes['link'] is String ? attributes['link'] as String : null,
  highlight: attributes['highlight'] is String
      ? attributes['highlight'] as String
      : null,
);

NoteBlock _block(List<InlineRun> runs, Map<String, dynamic> attributes) {
  final level = (attributes['indent'] is int ? attributes['indent'] as int : 0)
      .clamp(0, maxListIndent);
  final list = attributes['list'];
  final header = attributes['header'];
  final type = switch (list) {
    'bullet' => BlockType.bullet,
    'ordered' => BlockType.ordered,
    _ when isChecklistValue(list) => BlockType.check,
    _ =>
      header == 1
          ? BlockType.h1
          : header == 2
          ? BlockType.h2
          : header == 3
          ? BlockType.h3
          : attributes['blockquote'] == true
          ? BlockType.quote
          : attributes['code-block'] != null
          ? BlockType.code
          : BlockType.paragraph,
  };
  return NoteBlock(
    type: type,
    level: type == BlockType.paragraph ? 0 : level,
    done: list == 'checked',
    runs: runs,
  );
}

String plainTextOf(String? content) =>
    parseNoteBlocks(content).map((b) => b.text).join('\n').trim();

class CardLine {
  const CardLine.block(this.block, {this.marker})
    : checkedCount = null,
      isAllChecked = false;
  const CardLine.checked(int count, {required this.isAllChecked})
    : block = null,
      marker = null,
      checkedCount = count;

  final NoteBlock? block;
  final String? marker;
  final int? checkedCount;
  final bool isAllChecked;
}

List<CardLine> cardLinesOf(String? content) {
  final blocks = parseNoteBlocks(content);
  final markers = orderedMarkers(blocks);
  final out = <CardLine>[];
  var checked = 0;
  var unchecked = 0;
  void endList() {
    if (checked > 0) {
      out.add(
        CardLine.checked(checked, isAllChecked: unchecked == 0 && checked > 1),
      );
    }
    checked = 0;
    unchecked = 0;
  }

  for (final (index, block) in blocks.indexed) {
    if (block.isEmpty) continue;
    if (block.type == BlockType.check) {
      if (block.done) {
        checked++;
      } else {
        unchecked++;
        out.add(CardLine.block(block));
      }
      continue;
    }
    endList();
    out.add(CardLine.block(block, marker: markers[index]));
  }
  endList();
  return out;
}

class ListCounter {
  final _counts = List.filled(maxListIndent + 1, 0);

  /// The line's number, or 0 when it has none.
  int next(BlockType type, int level) {
    // A list goes on past a quote or code between its items.
    if (type == BlockType.quote || type == BlockType.code) return 0;
    _counts.fillRange(type.isList ? level + 1 : 0, _counts.length, 0);
    return type == BlockType.ordered ? ++_counts[level] : 0;
  }

  String? nextMarker(NoteBlock block) =>
      switch (next(block.type, block.level)) {
        0 => null,
        final number => '${orderedMarker(number, block.level)}.',
      };
}

List<String?> orderedMarkers(List<NoteBlock> blocks) {
  final counter = ListCounter();
  return [for (final block in blocks) counter.nextMarker(block)];
}

String orderedMarker(int number, int level) => switch (level % 3) {
  0 => '$number',
  1 => _letters(number),
  _ => _roman(number),
};

String _letters(int number) {
  var letters = '';
  for (var rest = number; rest > 0; rest = (rest - 1) ~/ 26) {
    letters = String.fromCharCode(97 + (rest - 1) % 26) + letters;
  }
  return letters;
}

const _romanNumerals = [
  (1000, 'm'),
  (900, 'cm'),
  (500, 'd'),
  (400, 'cd'),
  (100, 'c'),
  (90, 'xc'),
  (50, 'l'),
  (40, 'xl'),
  (10, 'x'),
  (9, 'ix'),
  (5, 'v'),
  (4, 'iv'),
  (1, 'i'),
];

String _roman(int number) {
  final roman = StringBuffer();
  var rest = number;
  for (final (value, numeral) in _romanNumerals) {
    while (rest >= value) {
      roman.write(numeral);
      rest -= value;
    }
  }
  return roman.toString();
}

final _eastAsian = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]',
  unicode: true,
);
final _word = RegExp(r'\S*[\p{L}\p{N}]\S*', unicode: true);

/// Spaced runs that hold a letter or number, and each Chinese or Japanese
/// character on its own.
int countWords(String text) =>
    _eastAsian.allMatches(text).length +
    _word.allMatches(text.replaceAll(_eastAsian, ' ')).length;

int wordCount(String? content) => countWords(plainTextOf(content));

String snippetTextOf(String? content) => parseNoteBlocks(
  content,
).map((b) => b.text.trim()).where((l) => l.isNotEmpty).join('\n');
