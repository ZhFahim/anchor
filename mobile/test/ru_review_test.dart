import 'package:anchor/l10n/l10n.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Russian locale and plural forms', () {
    const locale = Locale('ru', 'RU');
    expect(
      appLocaleFor(const [locale], AppLocalizations.supportedLocales),
      locale,
    );
    final ru = lookupAppLocalizations(locale);
    expect(ru.languageName, 'Русский');
    for (final n in [0, 1, 2, 5, 11, 12, 21, 22, 25, 101]) {
      final one = [1, 21, 101].contains(n);
      final few = [2, 22].contains(n);
      final note = one
          ? 'заметка'
          : few
          ? 'заметки'
          : 'заметок';
      final minute = one
          ? 'минуту'
          : few
          ? 'минуты'
          : 'минут';
      expect(ru.notesCount(n), '$n $note');
      expect(ru.authCodeLocked(n), endsWith('$n $minute.'));
    }
  });
}
