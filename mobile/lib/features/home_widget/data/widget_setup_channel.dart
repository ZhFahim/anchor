import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';

/// Android only: which widget the setup sheet is for and what it shows now.
class WidgetSetup {
  const WidgetSetup({required this.kind, this.show, this.tagId, this.noteId});

  /// `notes` for the Notes widget, `note` for the Note widget.
  final String kind;
  final String? show;
  final String? tagId;
  final String? noteId;

  bool get isNote => kind == 'note';
}

/// Talks to WidgetSetupActivity, which keeps what each widget shows.
class WidgetSetupChannel {
  static const _channel = MethodChannel('anchor/widget_setup');

  Future<WidgetSetup> load() async {
    final values = await _channel.invokeMapMethod<String, Object?>('load');
    return WidgetSetup(
      kind: values?['kind'] as String? ?? 'notes',
      show: values?['show'] as String?,
      tagId: values?['tagId'] as String?,
      noteId: values?['noteId'] as String?,
    );
  }

  Future<void> save({String? show, String? tagId, String? noteId}) => _channel
      .invokeMethod('save', {'show': show, 'tagId': tagId, 'noteId': noteId});

  Future<void> close() => _channel.invokeMethod('close');
}

/// A note as the setup sheet lists it.
class WidgetChoiceNote {
  const WidgetChoiceNote({
    required this.id,
    required this.title,
    required this.palette,
    required this.isPinned,
    required this.tagIds,
    required this.lines,
  });

  final String id;
  final String title;
  final String palette;
  final bool isPinned;
  final List<String> tagIds;

  /// The note's lines with words, first ones first.
  final List<({String text, bool isCheck})> lines;

  /// The title, or the first line of a note without one when that line is
  /// words, not a checklist item; the widgets name notes the same way.
  String? get name => title.isNotEmpty ? title : _nameLine?.text;

  String? get detail =>
      (_nameLine == null ? lines : lines.skip(1)).firstOrNull?.text;

  ({String text, bool isCheck})? get _nameLine {
    final first = lines.firstOrNull;
    return title.isEmpty && first != null && !first.isCheck ? first : null;
  }
}

/// The notes and tags in the widgets' snapshot; empty when there is none.
class WidgetChoices {
  const WidgetChoices({this.notes = const [], this.tags = const []});

  final List<WidgetChoiceNote> notes;
  final List<({String id, String name, String? color})> tags;

  static Future<WidgetChoices> read(File snapshot) async {
    try {
      return parse(await snapshot.readAsString());
    } on FileSystemException {
      return const WidgetChoices();
    } on FormatException {
      return const WidgetChoices();
    }
  }

  static WidgetChoices parse(String json) {
    final root = jsonDecode(json);
    if (root is! Map || root['signedIn'] != true) return const WidgetChoices();
    return WidgetChoices(
      notes: [
        for (final note in (root['notes'] as List?) ?? const [])
          if (note is Map)
            WidgetChoiceNote(
              id: note['id'] as String? ?? '',
              title: note['title'] as String? ?? '',
              palette: note['palette'] as String? ?? 'none',
              isPinned: note['pinned'] == true,
              tagIds: [
                for (final id in (note['tagIds'] as List?) ?? const [])
                  if (id is String) id,
              ],
              lines: [
                for (final line in (note['lines'] as List?) ?? const [])
                  if (line is Map &&
                      line['t'] is String &&
                      (line['t'] as String).isNotEmpty)
                    (text: line['t'] as String, isCheck: line['k'] == 'check'),
              ],
            ),
      ],
      tags: [
        for (final tag in (root['tags'] as List?) ?? const [])
          if (tag is Map)
            (
              id: tag['id'] as String? ?? '',
              name: tag['name'] as String? ?? '',
              color: tag['color'] as String?,
            ),
      ],
    );
  }
}
