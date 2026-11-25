import 'dart:convert';

import '../../notes/domain/note_blocks.dart';
import 'widget_snapshot.dart';

/// A tick or untick made on a home screen widget, waiting for the app.
class WidgetCheckAction {
  const WidgetCheckAction({
    required this.noteId,
    required this.index,
    required this.text,
    required this.isDone,
  });

  final String noteId;

  /// The item's line when the widget drew it, counted as [parseNoteBlocks]
  /// counts.
  final int index;
  final String text;
  final bool isDone;

  static WidgetCheckAction? fromJson(Object? json) {
    if (json is! Map || json['type'] != 'check') return null;
    final noteId = json['noteId'];
    final index = json['index'];
    final text = json['text'];
    final isDone = json['done'];
    if (noteId is! String || index is! int || text is! String) return null;
    if (isDone is! bool) return null;
    return WidgetCheckAction(
      noteId: noteId,
      index: index,
      text: text,
      isDone: isDone,
    );
  }
}

/// The line [action] means: its own line when that still holds the item,
/// else the nearest unchanged item with the same text. Null when there is
/// nothing left to change.
int? checkLineFor(List<NoteBlock> blocks, WidgetCheckAction action) {
  bool matches(int at) =>
      blocks[at].type == BlockType.check &&
      widgetItemText(blocks[at].text) == action.text;

  if (action.index < blocks.length && matches(action.index)) {
    return blocks[action.index].done == action.isDone ? null : action.index;
  }
  int? nearest;
  for (var at = 0; at < blocks.length; at++) {
    if (!matches(at) || blocks[at].done == action.isDone) continue;
    if (nearest == null ||
        (at - action.index).abs() < (nearest - action.index).abs()) {
      nearest = at;
    }
  }
  return nearest;
}

/// [content] with [action] applied, or null when it changes nothing.
String? applyCheckAction(String? content, WidgetCheckAction action) {
  if (content == null) return null;
  final Object? decoded;
  try {
    decoded = jsonDecode(content);
  } on FormatException {
    return null;
  }
  final ops = switch (decoded) {
    final List<dynamic> list => list,
    {'ops': final List<dynamic> list} => list,
    _ => null,
  };
  if (ops == null) return null;

  final line = checkLineFor(parseNoteBlocks(content), action);
  if (line == null) return null;

  final changed = _withLineList(
    ops,
    line,
    action.isDone ? 'checked' : 'unchecked',
  );
  if (changed == null) return null;
  return jsonEncode(
    decoded is Map
        ? {...decoded.cast<String, Object?>(), 'ops': changed}
        : changed,
  );
}

/// [ops] with the newline that ends line [line] set to [list]. Lines are
/// counted as [parseNoteBlocks] counts them: one for every newline.
List<Object?>? _withLineList(List<dynamic> ops, int line, String list) {
  final out = <Object?>[];
  var newlines = 0;
  var isSet = false;
  for (final op in ops) {
    final insert = op is Map ? op['insert'] : null;
    if (isSet || insert is! String || !insert.contains('\n')) {
      out.add(op);
      continue;
    }
    final count = '\n'.allMatches(insert).length;
    if (newlines + count <= line) {
      newlines += count;
      out.add(op);
      continue;
    }

    var at = -1;
    for (var seen = newlines; seen <= line; seen++) {
      at = insert.indexOf('\n', at + 1);
    }
    final attributes =
        (op['attributes'] as Map?)?.cast<String, Object?>() ?? const {};
    Map<String, Object?> piece(String text, Map<String, Object?> attrs) => {
      'insert': text,
      if (attrs.isNotEmpty) 'attributes': attrs,
    };

    if (at > 0) out.add(piece(insert.substring(0, at), attributes));
    out.add(piece('\n', {...attributes, 'list': list}));
    if (at < insert.length - 1) {
      out.add(piece(insert.substring(at + 1), attributes));
    }
    isSet = true;
  }
  return isSet ? out : null;
}
