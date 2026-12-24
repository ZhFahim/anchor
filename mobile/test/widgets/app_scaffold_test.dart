import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/widgets/app_buttons.dart';
import 'package:anchor/core/widgets/app_scaffold.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('a focused field scrolls up above the keyboard', (tester) async {
    tester.view
      ..physicalSize = const Size(1080, 2376)
      ..devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    const field = Key('field');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppScaffold(
          title: 'Sign in',
          slivers: [
            SliverList.list(
              children: const [
                SizedBox(height: 560),
                TextField(key: field),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.byKey(field));
    await tester.pump();

    const keyboard = 320.0;
    tester.view.viewInsets = const FakeViewPadding(bottom: keyboard * 3);
    await tester.pumpAndSettle();

    expect(
      tester.getRect(find.byKey(field)).bottom,
      lessThanOrEqualTo(792 - keyboard),
    );
  });

  // iPhone Duo open: the status bar takes an 84 wide column on the right.
  testWidgets('keeps the bar, content and bottom bar clear of a side inset', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(951 * 3, 669 * 3)
      ..devicePixelRatio = 3
      ..padding = const FakeViewPadding(right: 84 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);
    const action = Key('action');
    const content = Key('content');
    const bottomBar = Key('bottom bar');
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: AppScaffold(
          title: 'Notes',
          actions: [
            BarButton(
              key: action,
              icon: LucideIcons.ellipsis,
              label: 'More',
              onPressed: () {},
            ),
          ],
          slivers: const [
            SliverToBoxAdapter(child: SizedBox(key: content, height: 100)),
          ],
          bottomBar: const SizedBox(key: bottomBar, height: 52),
        ),
      ),
    );

    const safeRight = 951.0 - 84;
    expect(tester.getRect(find.byKey(action)).right, lessThan(safeRight));
    expect(tester.getRect(find.byKey(content)).left, 0);
    expect(tester.getRect(find.byKey(content)).right, safeRight);
    expect(tester.getRect(find.byKey(bottomBar)).right, safeRight - 16);
  });
}
