import 'dart:convert';

import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/core/widgets/pill.dart';
import 'package:anchor/features/home_widget/data/widget_setup_channel.dart';
import 'package:anchor/features/home_widget/presentation/widget_setup_app.dart';
import 'package:anchor/features/home_widget/presentation/widget_setup_sheet.dart';
import 'package:anchor/features/share_target/domain/share_context.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String _snapshot({bool isSignedIn = true}) => jsonEncode({
  'version': 1,
  'signedIn': isSignedIn,
  'tags': [
    {'id': 't1', 'name': 'Trips', 'color': '#E53935'},
    {'id': 't2', 'name': 'Work'},
  ],
  'reminders': const [],
  'notes': [
    {
      'id': 'a',
      'title': 'Groceries',
      'palette': 'yellow',
      'pinned': true,
      'tagIds': const [],
      'lines': [
        {'k': 'check', 't': 'Oat milk', 'd': false, 'i': 0},
        {'k': 'folded', 'n': 2},
      ],
    },
    {
      'id': 'b',
      'title': '',
      'palette': 'none',
      'pinned': false,
      'tagIds': ['t1'],
      'lines': [
        {'k': 'text', 't': 'Guest Wi-Fi'},
        {'k': 'text', 't': 'Password on the router'},
      ],
    },
  ],
});

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Scaffold(body: child),
);

void main() {
  test('reads the notes and tags the setup sheet offers', () {
    final choices = WidgetChoices.parse(_snapshot());
    expect(choices.notes.map((note) => note.id), ['a', 'b']);
    expect(choices.notes.first.name, 'Groceries');
    expect(choices.notes.first.detail, 'Oat milk');
    expect(choices.notes.first.isPinned, isTrue);
    expect(choices.notes.last.name, 'Guest Wi-Fi', reason: 'no title');
    expect(choices.notes.last.detail, 'Password on the router');
    expect(choices.notes.last.tagIds, ['t1']);
    expect(choices.tags.map((tag) => tag.name), ['Trips', 'Work']);
    expect(choices.tags.map((tag) => tag.color), ['#E53935', null]);
  });

  test('a note without a title that starts with a checklist has no name', () {
    final choices = WidgetChoices.parse(
      jsonEncode({
        'signedIn': true,
        'notes': [
          {
            'id': 'c',
            'title': '',
            'lines': [
              {'k': 'check', 't': 'Oat milk', 'd': false, 'i': 0},
              {'k': 'text', 't': 'Bring the coupons'},
            ],
          },
        ],
      }),
    );
    expect(choices.notes.single.name, isNull, reason: 'shown as Untitled');
    expect(choices.notes.single.detail, 'Oat milk');
  });

  test('offers nothing while signed out or when the snapshot is broken', () {
    expect(WidgetChoices.parse(_snapshot(isSignedIn: false)).notes, isEmpty);
    expect(() => WidgetChoices.parse('{'), throwsFormatException);
  });

  testWidgets('a tap on a note picks it', (tester) async {
    String? picked;
    await tester.pumpWidget(
      _host(
        WidgetNotePicker(
          choices: WidgetChoices.parse(_snapshot()),
          current: 'a',
          onPick: (id) => picked = id,
        ),
      ),
    );
    expect(find.text('PINNED'), findsOneWidget);
    expect(find.text('OTHERS'), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'wi-fi');
    await tester.pump();
    expect(find.text('Groceries'), findsNothing);

    await tester.tap(find.text('Guest Wi-Fi'));
    expect(picked, 'b');
  });

  testWidgets(
    'tags show only under Notes with a tag, and Done returns the tag',
    (tester) async {
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      (WidgetShow, String?)? done;
      await tester.pumpWidget(
        _host(
          WidgetNotesSettings(
            choices: WidgetChoices.parse(_snapshot()),
            setup: const WidgetSetup(kind: 'notes'),
            onDone: (show, tagId) => done = (show, tagId),
          ),
        ),
      );
      expect(find.byType(Pill), findsNothing);
      final showTop = tester.getTopLeft(find.text('SHOW')).dy;

      await tester.tap(find.text('Notes with a tag'));
      await tester.pump();
      expect(find.byType(Pill), findsNWidgets(2));
      await tester.tap(find.text('Work'));
      await tester.pump();
      expect(find.text('No notes with this tag'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('SHOW')).dy,
        showTop,
        reason: 'the preview keeps its height, whatever is picked',
      );

      await tester.tap(find.text('Done'));
      expect(done, (WidgetShow.tag, 't2'));
    },
  );

  testWidgets('many tags stay in one row, with the chosen one in sight', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final snapshot = jsonEncode({
      'signedIn': true,
      'notes': const [],
      'tags': [
        for (var n = 0; n < 16; n++) {'id': 't$n', 'name': 'Tag number $n'},
      ],
    });
    await tester.pumpWidget(
      _host(
        WidgetNotesSettings(
          choices: WidgetChoices.parse(snapshot),
          setup: const WidgetSetup(kind: 'notes', show: 'tag', tagId: 't15'),
          onDone: (_, _) {},
        ),
      ),
    );
    await tester.pumpAndSettle();

    Rect chip(String name) => tester.getRect(
      find.descendant(of: find.byType(PillButton), matching: find.text(name)),
    );
    final first = chip('Tag number 0');
    final chosen = chip('Tag number 15');
    expect(chosen.top, first.top, reason: 'one row');
    expect(
      find.text('No notes with this tag'),
      findsOneWidget,
      reason: 'the preview says what the widget will',
    );
    expect(chosen.left, greaterThanOrEqualTo(0));
    expect(chosen.right, lessThanOrEqualTo(393));
  });

  testWidgets('the widget setup app opens in the phone language', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(
      WidgetSetupApp(
        channel: WidgetSetupChannel(),
        setup: const WidgetSetup(kind: 'note'),
        choices: WidgetChoices.parse(_snapshot()),
        appearance: const ShareContext(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Notiz wählen'), findsOneWidget);
    final picker = tester.element(find.byType(WidgetNotePicker));
    expect(MaterialLocalizations.of(picker).copyButtonLabel, 'Kopieren');
  });
}
