import 'package:dart_quill_delta/dart_quill_delta.dart';

typedef WordCorrection = ({int at, int length, String corrected});

/// Null when less than half of [old] stays.
List<WordCorrection>? findWordCorrections(String old, String corrected) {
  final oldWords = _wordsOf(old);
  final newWords = _wordsOf(corrected);
  // One character for each different word.
  final codes = <String, int>{};
  Delta encode(List<String> words) => Delta()
    ..insert(
      String.fromCharCodes([
        for (final word in words) codes.putIfAbsent(word, () => codes.length),
      ]),
    );
  final changes = encode(
    oldWords,
  ).diff(encode(newWords), cleanupSemantic: false);

  final corrections = <WordCorrection>[];
  var (at, length, inserted) = (0, 0, '');
  var (oldIndex, newIndex) = (0, 0);
  var kept = old.length;
  void endCorrection() {
    if (length == 0 && inserted.isEmpty) return;
    corrections.add((at: at, length: length, corrected: inserted));
    at += length;
    kept -= length;
    (length, inserted) = (0, '');
  }

  for (final op in changes.toList()) {
    final count = op.length!;
    if (op.isInsert) {
      inserted += newWords.sublist(newIndex, newIndex += count).join();
      continue;
    }
    final text = oldWords.sublist(oldIndex, oldIndex += count).join();
    if (op.isDelete) {
      length += text.length;
    } else {
      endCorrection();
      at += text.length;
      newIndex += count;
    }
  }
  endCorrection();
  return kept * 2 < old.length ? null : corrections;
}

List<String> _wordsOf(String text) => [
  for (final match in _word.allMatches(text)) match[0]!,
];

final _word = RegExp(r"[\p{L}\p{M}\p{N}'’]+|[^]", unicode: true);
