/// What the home screen widgets show, written as JSON for the iPhone and
/// Android widgets. WidgetData.swift and WidgetSnapshot.kt read the same shape.
library;

import 'dart:convert';

import '../../../core/theme/tokens/anchor_tokens.dart';
import '../../notes/domain/note.dart';
import '../../notes/domain/note_blocks.dart';
import '../../reminders/domain/reminder_schedule.dart';
import '../../tags/domain/tag.dart';

const widgetSnapshotVersion = 1;

/// Lines a note sends to Android widgets, which scroll.
const maxWidgetLines = 40;

/// iPhone widgets show at most a name and 13 lines. Fewer lines also keep the
/// snapshot within a widget extension's memory.
const maxIosWidgetLines = 14;
const maxWidgetLineLength = 160;

/// Ten daily reminders still fill the window.
const maxWidgetReminders = 300;
const widgetReminderWindow = Duration(days: 30);

/// One line of a note as a widget draws it.
sealed class WidgetLine {
  const WidgetLine();

  Map<String, Object?> toJson();
}

class WidgetTextLine extends WidgetLine {
  const WidgetTextLine(this.kind, this.text, {this.level = 0, this.marker});

  /// text, heading, quote, code, bullet or number.
  final String kind;
  final String text;
  final int level;

  /// A numbered line's own number, such as "2." or "b.".
  final String? marker;

  @override
  Map<String, Object?> toJson() => {
    'k': kind,
    't': text,
    if (level > 0) 'l': level,
    'm': ?marker,
  };
}

class WidgetCheckLine extends WidgetLine {
  const WidgetCheckLine({
    required this.index,
    required this.text,
    required this.isDone,
    this.level = 0,
  });

  /// The item's line in the note, counted as [parseNoteBlocks] counts.
  final int index;
  final String text;
  final bool isDone;
  final int level;

  @override
  Map<String, Object?> toJson() => {
    'k': 'check',
    't': text,
    'd': isDone,
    'i': index,
    if (level > 0) 'l': level,
  };
}

/// Checked items at the end of a checklist, folded as the editor folds them.
class WidgetFoldedLine extends WidgetLine {
  const WidgetFoldedLine(this.count);

  final int count;

  @override
  Map<String, Object?> toJson() => {'k': 'folded', 'n': count};
}

class WidgetNoteLines {
  const WidgetNoteLines({
    required this.lines,
    required this.openCount,
    required this.checkedCount,
    required this.isCut,
  });

  final List<WidgetLine> lines;
  final int openCount;
  final int checkedCount;

  /// The note has more lines than [lines] holds.
  final bool isCut;
}

/// Blank lines and pictures are left out.
WidgetNoteLines widgetLinesOf(
  String? content, {
  int maxLines = maxWidgetLines,
}) {
  final blocks = parseNoteBlocks(content);
  final markers = orderedMarkers(blocks);
  final lines = <WidgetLine>[];
  var openCount = 0;
  var checkedCount = 0;

  var index = 0;
  while (index < blocks.length) {
    final block = blocks[index];
    if (block.type == BlockType.check) {
      var end = index;
      while (end < blocks.length && blocks[end].type == BlockType.check) {
        end++;
      }
      var foldFrom = end;
      while (foldFrom > index && blocks[foldFrom - 1].done) {
        foldFrom--;
      }
      var folded = 0;
      for (var at = index; at < end; at++) {
        final item = blocks[at];
        if (item.isEmpty) continue;
        if (item.done) {
          checkedCount++;
        } else {
          openCount++;
        }
        if (at >= foldFrom) {
          folded++;
        } else {
          lines.add(
            WidgetCheckLine(
              index: at,
              text: widgetItemText(item.text),
              isDone: item.done,
              level: item.level,
            ),
          );
        }
      }
      if (folded > 0) lines.add(WidgetFoldedLine(folded));
      index = end;
      continue;
    }

    if (!block.isEmpty) {
      lines.add(
        WidgetTextLine(
          switch (block.type) {
            BlockType.h1 || BlockType.h2 || BlockType.h3 => 'heading',
            BlockType.quote => 'quote',
            BlockType.code => 'code',
            BlockType.bullet => 'bullet',
            BlockType.ordered => 'number',
            _ => 'text',
          },
          _shortened(
            block.type == BlockType.code ? block.text : block.text.trim(),
          ),
          level: block.level,
          marker: markers[index],
        ),
      );
    }
    index++;
  }

  return WidgetNoteLines(
    lines: lines.length > maxLines ? lines.sublist(0, maxLines) : lines,
    openCount: openCount,
    checkedCount: checkedCount,
    isCut: lines.length > maxLines,
  );
}

/// The text a widget gets for a checklist item and sends back with a tick.
String widgetItemText(String text) => _shortened(text.trim());

String _shortened(String text) {
  if (text.length <= maxWidgetLineLength) return text;
  var end = maxWidgetLineLength;
  // Don't split a surrogate pair.
  if ((text.codeUnitAt(end - 1) & 0xFC00) == 0xD800) end--;
  return text.substring(0, end);
}

Map<String, Object?> widgetNoteJson(Note note, WidgetNoteLines lines) => {
  'id': note.id,
  'title': storedTitleOf(note.title),
  'palette': AnchorBackgrounds.of(note.background).palette,
  'pinned': note.isPinned,
  'canEdit': note.canEdit,
  'reminder': note.hasReminder,
  'tagIds': note.tagIds,
  'open': lines.openCount,
  'checked': lines.checkedCount,
  'more': lines.isCut,
  'lines': [for (final line in lines.lines) line.toJson()],
};

class WidgetReminder {
  const WidgetReminder({
    required this.noteId,
    required this.at,
    required this.isRepeating,
  });

  final String noteId;
  final DateTime at;
  final bool isRepeating;

  Map<String, Object?> toJson() => {
    'noteId': noteId,
    'at': at.millisecondsSinceEpoch,
    'repeats': isRepeating,
  };
}

/// Every ring in the next [widgetReminderWindow], soonest first, so a widget
/// can move on by itself as each one passes.
List<WidgetReminder> upcomingReminders(
  Iterable<Note> notes, {
  required DateTime now,
}) {
  final until = now.add(widgetReminderWindow);
  final rings = <WidgetReminder>[
    for (final note in notes)
      if (note.reminder case final reminder?)
        for (final at in nextOccurrences(
          reminder,
          from: now,
          // A daily reminder, the most frequent, rings once a day.
          count: widgetReminderWindow.inDays + 1,
        ))
          if (at.isBefore(until))
            WidgetReminder(
              noteId: note.id,
              at: at,
              isRepeating: reminder.recurrence.repeats,
            ),
  ]..sort((a, b) => a.at.compareTo(b.at));
  return rings.length > maxWidgetReminders
      ? rings.sublist(0, maxWidgetReminders)
      : rings;
}

/// [notes] come already JSON encoded, in the order the widgets show them.
String widgetSnapshotJson({
  required bool isSignedIn,
  required List<String> notes,
  required Iterable<Tag> tags,
  required List<WidgetReminder> reminders,
  required DateTime now,
}) {
  final head = jsonEncode({
    'version': widgetSnapshotVersion,
    'signedIn': isSignedIn,
    'writtenAt': now.millisecondsSinceEpoch,
    'tags': [
      for (final tag in sortTagsByName(tags.where((tag) => !tag.isDeleted)))
        {'id': tag.id, 'name': tag.name, 'color': ?tag.color},
    ],
    'reminders': [for (final reminder in reminders) reminder.toJson()],
  });
  return '${head.substring(0, head.length - 1)},"notes":[${notes.join(',')}]}';
}
