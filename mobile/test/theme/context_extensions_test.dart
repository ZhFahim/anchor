import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/theme/context_extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // iPhone Duo open: the status bar takes an 84 wide column on the right.
  testWidgets('a tooltip near the edge stays clear of a side inset', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(951 * 3, 669 * 3)
      ..devicePixelRatio = 3
      ..padding = const FakeViewPadding(right: 84 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);
    const target = Key('target');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => Stack(
              children: [
                Positioned(
                  right: 84,
                  top: 300,
                  child: Tooltip(
                    message: 'Strikethrough and more',
                    positionDelegate: context.safeTooltipPosition,
                    child: const SizedBox(key: target, width: 44, height: 44),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.longPress(find.byKey(target));
    await tester.pumpAndSettle();

    final label = tester.getRect(find.text('Strikethrough and more'));
    expect(label.right, lessThanOrEqualTo(951 - 84));
  });
}
