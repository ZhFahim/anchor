import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:home_widget/home_widget.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/router/pending_launch_route.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/logging/log_tags.dart';
import '../../../core/session/active_user_id_provider.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../notes/data/repository/notes_repository.dart';
import '../../notes/presentation/notes_controller.dart';
import '../../notes/presentation/notes_view_options.dart';
import '../../tags/presentation/tags_controller.dart';
import '../domain/widget_check.dart';
import '../domain/widget_links.dart';
import '../domain/widget_snapshot.dart';
import 'widget_snapshot_writer.dart';
import 'widget_store.dart';

part 'home_widget_service.g.dart';

bool get _hasWidgets => Platform.isAndroid || Platform.isIOS;

const _writeDelay = Duration(milliseconds: 600);

/// Keeps the widgets' snapshot in step with the notes.
@Riverpod(keepAlive: true)
class HomeWidgetSync extends _$HomeWidgetSync {
  final _writer = WidgetSnapshotWriter(
    maxLinesPerNote: Platform.isIOS ? maxIosWidgetLines : maxWidgetLines,
  );
  Timer? _timer;
  Future<void>? _writing;
  bool _isSignedIn = false;

  @override
  void build() {
    if (!_hasWidgets) return;
    // Wait for auth: a null user while it loads is not a sign-out.
    if (ref.watch(authControllerProvider).isLoading) return;
    _isSignedIn = ref.watch(activeUserIdProvider) != null;
    ref.onDispose(() {
      _timer?.cancel();
      _timer = null;
    });

    if (_isSignedIn) {
      void changed(Object? _, Object? _) => _schedule();
      ref.listen(allActiveNotesProvider, changed);
      ref.listen(tagsControllerProvider, changed);
      ref.listen(notesViewOptionsProvider, changed);
    }
    _schedule();
  }

  /// Writes again soon, for a tick saved by a widget.
  void refresh() => _schedule();

  void _schedule() => _timer ??= Timer(_writeDelay, () {
    _timer = null;
    final previous = _writing ?? Future<void>.value();
    _writing = previous.then((_) => _write()).whenComplete(() {
      _writing = null;
    });
  });

  Future<void> _write() async {
    try {
      final store = await WidgetStore.find();
      if (store == null) return;
      final notes = ref.read(allActiveNotesProvider).value;
      final tags = ref.read(tagsControllerProvider).value;
      if (_isSignedIn && (notes == null || tags == null)) return;
      final options =
          ref.read(notesViewOptionsProvider).value ?? const NotesViewOptions();
      final pending = await store.pendingActions();
      final json = _writer.build(
        isSignedIn: _isSignedIn,
        notes: [...?notes]..sort(noteComparator(options)),
        tags: tags ?? const [],
        pending: [for (final entry in pending) entry.action],
        now: DateTime.now(),
      );
      await store.writeSnapshot(json);
      await WidgetStore.reload();
    } catch (error, stack) {
      AppLogger.instance.error(
        LogTags.homeWidget,
        'Writing the widget snapshot failed',
        error: error,
        stackTrace: stack,
      );
    }
  }
}

/// Applies the ticks people made on the widgets: when the app starts, comes
/// back, and on Android as soon as a widget saves one.
@Riverpod(keepAlive: true)
class HomeWidgetActions extends _$HomeWidgetActions {
  Future<void>? _running;
  bool _isRunAgain = false;
  NotesRepository? _notes;

  @override
  void build() {
    _notes = null;
    if (!_hasWidgets) return;
    if (ref.watch(authControllerProvider).isLoading) return;
    if (ref.watch(activeUserIdProvider) == null) return;
    final notes = ref.watch(notesRepositoryProvider);
    _notes = notes;

    void run() => _run(notes);
    WidgetStore.listen(run);
    final lifecycle = AppLifecycleListener(onResume: run);
    ref.onDispose(() {
      WidgetStore.listen(null);
      lifecycle.dispose();
    });
    run();
  }

  /// Applies the ticks saved so far. A note opened from a widget waits for it
  /// before it starts.
  Future<void> settle() {
    final notes = _notes;
    if (notes == null) return Future.value();
    _run(notes);
    return _running ?? Future.value();
  }

  void _run(NotesRepository notes) {
    if (_running != null) {
      _isRunAgain = true;
      return;
    }
    _running = () async {
      do {
        _isRunAgain = false;
        await _applyAll(notes);
      } while (_isRunAgain);
    }().whenComplete(() => _running = null);
  }

  Future<void> _applyAll(NotesRepository notes) async {
    try {
      final store = await WidgetStore.find();
      if (store == null) return;
      final pending = await store.pendingActions();
      for (final (:file, :action) in pending) {
        final note = await notes.getNote(action.noteId);
        if (note != null && note.isActive && note.canEdit) {
          final content = applyCheckAction(note.content, action);
          if (content != null) {
            await notes.updateNote(note.copyWith(content: content));
          }
        }
        await store.deleteAction(file);
      }
      if (pending.isNotEmpty) {
        ref.read(homeWidgetSyncProvider.notifier).refresh();
      }
    } catch (error, stack) {
      AppLogger.instance.error(
        LogTags.homeWidget,
        'Applying widget ticks failed',
        error: error,
        stackTrace: stack,
      );
    }
  }
}

/// Cold-start taps go through `initializeApp`.
@Riverpod(keepAlive: true)
class HomeWidgetLaunchHandler extends _$HomeWidgetLaunchHandler {
  @override
  void build() {
    if (!_hasWidgets) return;

    final pending = PendingLaunchRoute(ref);
    void open(Uri? uri) {
      final route = widgetRouteFor(
        uri,
        nonce: DateTime.now().microsecondsSinceEpoch,
      );
      if (route != null) pending.open(route);
    }

    final subscription = HomeWidget.widgetClicked.listen(open);
    ref.onDispose(subscription.cancel);
    // A small widget or a control that started the app left its link here.
    if (Platform.isIOS) unawaited(WidgetStore.takeLink().then(open));
  }
}
