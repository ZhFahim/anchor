import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/context_extensions.dart';
import '../../../core/theme/system_bars.dart';
import '../../../core/widgets/anchor_sheet.dart';
import '../../../l10n/l10n.dart';
import '../../share_target/data/share_inbox.dart';
import '../../share_target/domain/share_context.dart';
import '../data/widget_setup_channel.dart';
import '../data/widget_store.dart';
import 'widget_setup_sheet.dart';

/// Android's sheet for what a Notes or Note widget shows. It reads the
/// widgets' snapshot, never the notes database.
Future<void> runWidgetSetup() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  final channel = WidgetSetupChannel();
  final setup = await channel.load();
  final store = await WidgetStore.find();
  final choices = store == null
      ? const WidgetChoices()
      : await WidgetChoices.read(store.snapshotFile);
  final appearance =
      await (await ShareInbox.find())?.readContext() ?? const ShareContext();
  runApp(
    WidgetSetupApp(
      channel: channel,
      setup: setup,
      choices: choices,
      appearance: appearance,
    ),
  );
}

class WidgetSetupApp extends StatelessWidget {
  const WidgetSetupApp({
    super.key,
    required this.channel,
    required this.setup,
    required this.choices,
    required this.appearance,
  });

  final WidgetSetupChannel channel;
  final WidgetSetup setup;
  final WidgetChoices choices;

  /// The app's theme and density, as the app last wrote them for the share sheet.
  final ShareContext appearance;

  @override
  Widget build(BuildContext context) {
    final density = appearance.density;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => context.l10n.appName,
      color: Colors.transparent,
      theme: AppTheme.light(density),
      darkTheme: AppTheme.dark(density),
      themeMode: appearance.themeMode,
      themeAnimationStyle: AnimationStyle.noAnimation,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: appLocaleFor,
      builder: (context, child) {
        // The status bar sits over the home screen.
        final behind = systemBarsStyle(
          dark: MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: context.systemBars.copyWith(
            statusBarBrightness: behind.statusBarBrightness,
            statusBarIconBrightness: behind.statusBarIconBrightness,
          ),
          child: child!,
        );
      },
      home: _SheetHost(app: this),
    );
  }
}

class _SheetHost extends StatefulWidget {
  const _SheetHost({required this.app});

  final WidgetSetupApp app;

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  WidgetSetupApp get _app => widget.app;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  /// The sheet slides away first; then the choice is saved and the screen
  /// closes.
  Future<void> _open() async {
    final gone = Completer<void>();
    final l10n = context.l10n;
    final setup = _app.setup;
    final choice =
        await showAnchorSheet<({String? show, String? tagId, String? noteId})>(
          context,
          detent: setup.isNote ? SheetDetent.medium : SheetDetent.fit,
          canGrow: setup.isNote,
          semanticLabel: setup.isNote
              ? l10n.widgetChooseNote
              : l10n.widgetSetupNotesTitle,
          onGone: gone.complete,
          builder: (sheetContext) => setup.isNote
              ? WidgetNotePicker(
                  choices: _app.choices,
                  current: setup.noteId,
                  onPick: (noteId) => Navigator.of(
                    sheetContext,
                  ).pop((show: null, tagId: null, noteId: noteId)),
                )
              : WidgetNotesSettings(
                  choices: _app.choices,
                  setup: setup,
                  onDone: (show, tagId) => Navigator.of(
                    sheetContext,
                  ).pop((show: show.name, tagId: tagId, noteId: null)),
                ),
        );
    await gone.future;
    if (choice == null) return _app.channel.close();
    await _app.channel.save(
      show: choice.show,
      tagId: choice.tagId,
      noteId: choice.noteId,
    );
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
