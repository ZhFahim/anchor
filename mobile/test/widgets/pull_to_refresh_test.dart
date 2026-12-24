import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/widgets/app_scaffold.dart';
import 'package:anchor/features/notes/presentation/widgets/pull_to_refresh.dart';
import 'package:anchor/l10n/l10n.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _english = lookupAppLocalizations(const Locale('en'));

void main() {
  Future<int> pullDown(
    WidgetTester tester, {
    required bool isSynced,
    bool isOnline = true,
  }) async {
    var syncs = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppScaffold(
          title: 'Notes',
          physics: const BouncingScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          refreshSliver: PullToRefresh(
            isOnline: () => isOnline,
            onSync: () async {
              syncs++;
              return isSynced;
            },
          ),
          slivers: [
            SliverList.list(
              children: [
                for (var i = 0; i < 30; i++)
                  SizedBox(height: 60, child: Text('Note $i')),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.drag(find.text('Note 0'), const Offset(0, 300));
    return syncs;
  }

  Future<bool> shows(WidgetTester tester, String text) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text(text).evaluate().isNotEmpty) return true;
    }
    return false;
  }

  testWidgets('a pull below the bar syncs and says it is up to date', (
    tester,
  ) async {
    await pullDown(tester, isSynced: true);
    expect(await shows(tester, _english.pullUpToDate), isTrue);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a pull that fails to sync says so', (tester) async {
    await pullDown(tester, isSynced: false);
    expect(await shows(tester, _english.pullFailed), isTrue);
    expect(find.text(_english.pullUpToDate), findsNothing);
    await tester.pump(const Duration(seconds: 3));
  });

  // iPhone Duo closed: the status bar takes an 84 wide column on the right.
  testWidgets('the message stays clear of a side inset', (tester) async {
    tester.view
      ..physicalSize = const Size(466 * 3, 678 * 3)
      ..devicePixelRatio = 3
      ..padding = const FakeViewPadding(right: 84 * 3, bottom: 34 * 3);
    addTearDown(tester.view.reset);
    await pullDown(tester, isSynced: true, isOnline: false);
    expect(await shows(tester, _english.pullOffline), isTrue);

    final message = tester.getRect(find.text(_english.pullOffline));
    expect(message.left, greaterThanOrEqualTo(0));
    expect(message.right, lessThanOrEqualTo(466 - 84));
    await tester.pump(const Duration(seconds: 3));
  });
}
