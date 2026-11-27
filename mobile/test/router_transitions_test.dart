import 'package:anchor/core/motion/springs.dart';
import 'package:anchor/core/theme/app_theme.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<ModalRoute<Object?>> pushNext(
    WidgetTester tester,
    TargetPlatform platform,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('home')),
        GoRoute(path: '/next', builder: (_, _) => const Text('next')),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.light().copyWith(platform: platform),
        routerConfig: router,
      ),
    );
    router.push('/next');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    return ModalRoute.of(tester.element(find.text('next')))!;
  }

  testWidgets('a pushed route slides in on Android', (tester) async {
    final route = await pushNext(tester, TargetPlatform.android);
    expect(route, isA<MaterialRouteTransitionMixin<Object?>>());
    expect(route.transitionDuration, Spring.smooth.duration);
    expect(find.text('home'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('home'), findsNothing);
  });

  testWidgets('a pushed route slides in with the back swipe on iOS', (
    tester,
  ) async {
    final route = await pushNext(tester, TargetPlatform.iOS);
    expect(route, isA<MaterialRouteTransitionMixin<Object?>>());
    expect(route.transitionDuration, Spring.smooth.duration);
    expect(find.byType(CupertinoPageTransition), findsWidgets);
    await tester.pumpAndSettle();
    expect((route as PageRoute<Object?>).popGestureEnabled, isTrue);
  });
}
