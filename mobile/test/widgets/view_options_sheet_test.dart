import 'package:anchor/core/theme/app_theme.dart';
import 'package:anchor/features/notes/presentation/notes_view_options.dart';
import 'package:anchor/features/notes/presentation/widgets/view_options_sheet.dart';
import 'package:anchor/l10n/l10n.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _Options extends NotesViewOptionsNotifier {
  @override
  Future<NotesViewOptions> build() async => const NotesViewOptions();

  @override
  Future<void> setSortDirection(bool isAscending) async =>
      state = AsyncData(state.value!.copyWith(isAscending: isAscending));
}

void main() {
  testWidgets('the order choice can be reached on a short screen', (
    tester,
  ) async {
    // A phone held sideways.
    tester.view.physicalSize = const Size(915, 412) * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 20 * 3);
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [notesViewOptionsProvider.overrideWith(_Options.new)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: AppTheme.light(),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showViewOptionsSheet(context),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Oldest first'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Oldest first'));
    await tester.pumpAndSettle();

    expect(container.read(notesViewOptionsProvider).value!.isAscending, isTrue);
  });
}
