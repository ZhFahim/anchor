import 'package:anchor/core/widgets/app_text_magnifier.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoMagnifier;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _channel = MethodChannel('anchor/magnifier');

void main() {
  const iOS = TargetPlatformVariant({TargetPlatform.iOS});
  final calls = <MethodCall>[];
  late bool isShownByIOS;

  setUp(() {
    calls.clear();
    isShownByIOS = true;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return call.method == 'move' ? isShownByIOS : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  });

  /// iOS's empty reply on a channel the app hasn't registered.
  void removeChannel() => TestDefaultBinaryMessengerBinding
      .instance
      .defaultBinaryMessenger
      .setMockMessageHandler(_channel.name, (_) async => null);

  Future<TestGesture> longPressField(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(100),
            child: TextField(
              controller: TextEditingController(text: 'one two three'),
              magnifierConfiguration: AppTextMagnifier.configuration,
            ),
          ),
        ),
      ),
    );
    final field = tester.getRect(find.byType(EditableText));
    final gesture = await tester.startGesture(
      field.centerLeft + const Offset(20, 0),
    );
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
    return gesture;
  }

  testWidgets("a text field shows iOS's own magnifier at the caret and hides "
      'it when the finger lifts', (tester) async {
    final gesture = await longPressField(tester);
    final field = tester.getRect(find.byType(EditableText));
    expect(calls.map((call) => call.method).toSet(), {'move'});
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    final place = calls.last.arguments as Map<Object?, Object?>;
    expect(place['x'], moreOrLessEquals(field.left + 50, epsilon: 1));
    expect(place['caretTop'], inInclusiveRange(field.top - 2, field.bottom));
    expect(place['caretHeight'], greaterThan(10));
    expect(find.byType(RawMagnifier), findsNothing);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(calls.last.method, 'hide');
  }, variant: iOS);

  testWidgets(
    "a text field shows Flutter's copy over the caret before iOS 17",
    (tester) async {
      removeChannel();
      final gesture = await longPressField(tester);
      final field = tester.getRect(find.byType(EditableText));
      await gesture.moveBy(const Offset(30, 0));
      await tester.pumpAndSettle();
      final lens = tester.getRect(find.byType(CupertinoMagnifier));
      expect(lens.center.dx, moreOrLessEquals(field.left + 50, epsilon: 1));
      expect(lens.bottom, lessThan(field.top));
      final magnifier = tester.widget<RawMagnifier>(find.byType(RawMagnifier));
      final focus = lens.center + magnifier.focalPointOffset;
      expect(focus.dx, moreOrLessEquals(field.left + 50, epsilon: 1));
      expect(focus.dy, inInclusiveRange(field.top, field.bottom));

      await gesture.up();
      await tester.pumpAndSettle();
      expect(find.byType(RawMagnifier), findsNothing);
    },
    variant: iOS,
  );

  testWidgets("the copy goes when iOS shows its own", (tester) async {
    isShownByIOS = false;
    final gesture = await longPressField(tester);
    expect(find.byType(CupertinoMagnifier), findsOneWidget);
    isShownByIOS = true;
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await tester.pump();
    expect(find.byType(CupertinoMagnifier), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
  }, variant: iOS);

  testWidgets("Android gets Anchor's and asks nothing of iOS", (tester) async {
    final gesture = await longPressField(tester);
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    expect(find.byType(RawMagnifier), findsOneWidget);
    expect(find.byType(CupertinoMagnifier), findsNothing);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.byType(RawMagnifier), findsNothing);
    expect(calls, isEmpty);
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
