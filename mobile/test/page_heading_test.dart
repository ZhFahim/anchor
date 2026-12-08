import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/widgets/page_heading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<String> _shownTitle(WidgetTester tester, double width) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: width,
            child: const PageHeading(
              title: 'Check your authenticator app',
              subtitle: 'Enter the 6-digit code.',
            ),
          ),
        ),
      ),
    ),
  );
  return tester.widget<Text>(find.textContaining('authenticator')).data!;
}

// Tests draw every letter as a square as wide as the font size (28), so the
// whole title is about 780 wide and its last two words about 470.
void main() {
  testWidgets('a title that fits stays as it is', (tester) async {
    expect(await _shownTitle(tester, 900), 'Check your authenticator app');
  });

  testWidgets('a title that wraps keeps its last two words together', (
    tester,
  ) async {
    expect(await _shownTitle(tester, 600), 'Check your authenticator\u00A0app');
  });

  testWidgets('words too wide to share a line still wrap', (tester) async {
    expect(await _shownTitle(tester, 400), 'Check your authenticator app');
  });
}
