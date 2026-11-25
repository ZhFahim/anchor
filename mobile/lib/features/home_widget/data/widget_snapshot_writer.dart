import 'dart:convert';

import '../../notes/domain/note.dart';
import '../../tags/domain/tag.dart';
import '../domain/widget_check.dart';
import '../domain/widget_snapshot.dart';

/// Builds the snapshot, encoding again only the notes that changed.
class WidgetSnapshotWriter {
  WidgetSnapshotWriter({this.maxLinesPerNote = maxWidgetLines});

  final int maxLinesPerNote;
  final Map<String, ({Note note, String json})> _encoded = {};

  /// [pending] ticks are laid over their notes, so writing can't undo a tick
  /// the app hasn't applied yet.
  String build({
    required bool isSignedIn,
    required List<Note> notes,
    required Iterable<Tag> tags,
    required List<WidgetCheckAction> pending,
    required DateTime now,
  }) {
    if (!isSignedIn) {
      _encoded.clear();
      return widgetSnapshotJson(
        isSignedIn: false,
        notes: const [],
        tags: const [],
        reminders: const [],
        now: now,
      );
    }

    final pendingOf = <String, List<WidgetCheckAction>>{};
    for (final action in pending) {
      (pendingOf[action.noteId] ??= []).add(action);
    }
    final encoded = [
      for (final note in notes) _encode(note, pendingOf[note.id]),
    ];
    final listed = {for (final note in notes) note.id};
    _encoded.removeWhere((id, _) => !listed.contains(id));

    return widgetSnapshotJson(
      isSignedIn: true,
      notes: encoded,
      tags: tags,
      reminders: upcomingReminders(notes, now: now),
      now: now,
    );
  }

  String _encode(Note note, List<WidgetCheckAction>? pending) {
    if (pending == null) {
      final known = _encoded[note.id];
      if (known != null && known.note == note) return known.json;
    }
    var content = note.content;
    for (final action in pending ?? const <WidgetCheckAction>[]) {
      content = applyCheckAction(content, action) ?? content;
    }
    final json = jsonEncode(
      widgetNoteJson(note, widgetLinesOf(content, maxLines: maxLinesPerNote)),
    );
    if (pending == null) {
      _encoded[note.id] = (note: note, json: json);
    } else {
      _encoded.remove(note.id);
    }
    return json;
  }
}
