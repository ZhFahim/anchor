import 'dart:io';

import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/theme/app_typography.dart';
import 'package:anchor/core/widgets/segmented_control.dart';
import 'package:anchor/l10n/app_localizations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(AppTypography.sans)..addFont(
          File(
            'assets/fonts/DMSans-Variable.ttf',
          ).readAsBytes().then((bytes) => ByteData.sublistView(bytes)),
        ))
        .load();
  });

  Future<void> pump(
    WidgetTester tester,
    List<String> labels, {
    required double width,
    double textScale = 1,
    int chosen = 0,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
          child: Center(
            child: SizedBox(
              width: width,
              child: StatefulBuilder(
                builder: (context, setState) => SegmentedControl<int>(
                  semanticLabel: 'Picker',
                  value: chosen,
                  onChanged: (value) => setState(() => chosen = value),
                  segments: [
                    for (final (i, label) in labels.indexed)
                      Segment(value: i, label: label),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool isCut(WidgetTester tester, String label) {
    final text = tester.renderObject<RenderParagraph>(
      find.descendant(of: find.text(label), matching: find.byType(RichText)),
    );
    return text.getMaxIntrinsicWidth(double.infinity) > text.size.width + 0.01;
  }

  double centerOf(WidgetTester tester, String label) =>
      tester.getCenter(find.text(label)).dx -
      tester.getTopLeft(find.byType(SegmentedControl<int>)).dx;

  testWidgets('segments are equally wide when every label fits', (
    tester,
  ) async {
    await pump(tester, ['One', 'Longer', 'Two'], width: 308);

    // 4 around the track, 4 between segments of 97.33.
    expect(centerOf(tester, 'One'), closeTo(52.7, 0.1));
    expect(centerOf(tester, 'Longer'), closeTo(154, 0.1));
    expect(centerOf(tester, 'Two'), closeTo(255.3, 0.1));
  });

  testWidgets('no log filter is cut off in any language on a 360 wide phone', (
    tester,
  ) async {
    for (final locale in AppLocalizations.supportedLocales) {
      final l10n = lookupAppLocalizations(locale);
      final labels = [
        l10n.logsAll,
        l10n.logsErrors,
        l10n.logsWarnings,
        l10n.logsInfo,
        l10n.logsDebug,
      ];
      await pump(tester, labels, width: 328);

      expect(find.byType(Scrollable), findsNothing, reason: '$locale');
      for (final label in labels) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(isCut(tester, label), isFalse, reason: '$locale: $label');
      }
    }
  });

  testWidgets('a row that is too wide scrolls to the chosen segment', (
    tester,
  ) async {
    const labels = ['Täglich', 'Wöchentlich', 'Monatlich', 'Jährlich'];
    await pump(tester, labels, width: 264, textScale: 1.3, chosen: 3);

    final control = tester.getRect(find.byType(SegmentedControl<int>));
    void expectInView(String label) {
      final text = tester.getRect(find.text(label));
      expect(text.left, greaterThanOrEqualTo(control.left), reason: label);
      expect(text.right, lessThanOrEqualTo(control.right), reason: label);
      expect(isCut(tester, label), isFalse, reason: label);
    }

    expectInView('Jährlich');
    for (final label in ['Monatlich', 'Wöchentlich', 'Täglich']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expectInView(label);
    }
  });
}
