import 'dart:ui';

import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';

String get dateLocale => dateLocaleOf(
  appLocaleFor(
    PlatformDispatcher.instance.locales,
    AppLocalizations.supportedLocales,
  ),
);

/// The closest locale intl has dates for: `de` for `de_DE`, which it lacks.
/// Traditional Chinese takes Hong Kong's dates in Hong Kong and Macau, and
/// Taiwan's everywhere else.
String dateLocaleOf(Locale locale) => [
  locale.toString(),
  if (locale.languageCode == 'zh' && locale.scriptCode == 'Hant')
    const {'HK', 'MO'}.contains(locale.countryCode) ? 'zh_HK' : 'zh_TW',
  locale.languageCode,
].firstWhere(DateFormat.localeExists, orElse: () => 'en');

String clockLabel(DateTime time, {bool? is24Hour}) =>
    ((is24Hour ?? PlatformDispatcher.instance.alwaysUse24HourFormat)
            ? DateFormat.Hm(dateLocale)
            : DateFormat.jm(dateLocale))
        .format(time);
