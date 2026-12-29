import 'package:anchor/features/notes/presentation/editor/word_corrections.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String correct(String old, List<WordCorrection> corrections) =>
      corrections.reversed.fold(
        old,
        (text, word) =>
            text.replaceRange(word.at, word.at + word.length, word.corrected),
      );

  test('finds each word that differs, whole', () {
    expect(findWordCorrections('He go to the park', 'He went to the park'), [
      (at: 3, length: 2, corrected: 'went'),
    ]);
    expect(
      findWordCorrections(
        'Their going home, and its late.',
        "They're going home, and it's late!",
      ),
      [
        (at: 0, length: 5, corrected: "They're"),
        (at: 22, length: 3, corrected: "it's"),
        (at: 30, length: 1, corrected: '!'),
      ],
    );
  });

  test('finds words put in and taken out, across lines and languages', () {
    for (final (old, corrected) in [
      ('We went home', 'We all went home'),
      ('We went went home', 'We went home'),
      ('one\ntwo\nthree four', 'one\ntwo\n\nthree four five'),
      ('مرحبا يا عالم', 'مرحبا بك يا عالم'),
      ('pack 👩‍💻 and tea', 'pack 👩‍💻, and tea'),
    ]) {
      expect(correct(old, findWordCorrections(old, corrected)!), corrected);
    }
  });

  test('is null for one word and for other text', () {
    for (final (old, other) in [
      ('eh', 'he '),
      ('recieve', 'receive'),
      ('Read the last chapter', 'Send the last letter to the bank'),
      ('Buy milk and eggs', 'Call the bank and pay the rent'),
    ]) {
      expect(findWordCorrections(old, other), isNull, reason: other);
    }
  });
}
