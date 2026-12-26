import 'dart:convert';

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_quill/flutter_quill.dart';

import '../../domain/note_blocks.dart';

extension OwnUndoStep on QuillController {
  /// Quill merges edits made close together into one Undo step.
  bool ownUndoStep(bool Function() edit) {
    final history = document.history;
    final lastRecorded = history.lastRecorded;
    history.lastRecorded = 0;
    final didEdit = edit();
    history.lastRecorded = didEdit ? 0 : lastRecorded;
    return didEdit;
  }
}

/// Makes edits from outside the text and follows what is typed after the last
/// one, so that its Undo keeps it.
class UndoableEdits {
  UndoableEdits({
    required QuillController controller,
    required ValueChanged<Delta> compose,
  }) : _controller = controller,
       _compose = compose;

  final QuillController _controller;
  final ValueChanged<Delta> _compose;

  UndoableEdit? _last;

  UndoableEdit make(Delta change, {required int count}) {
    final edit = UndoableEdit._(
      this,
      count,
      change,
      _controller.document.toDelta(),
    );
    _controller.ownUndoStep(() {
      _compose(change);
      return true;
    });
    edit._steps = _controller.document.history.stack.undo.length;
    return _last = edit;
  }

  /// Call for each change of the note.
  void follow(DocChange change) {
    final edit = _last;
    if (edit == null) return;
    if (!edit._hasSeenOwnChange) {
      edit._hasSeenOwnChange = change.change == edit._change;
    } else if (_controller.document.history.stack.undo.length < edit._steps) {
      _last = null;
    } else {
      edit._since = edit._since.compose(change.change);
    }
  }

  /// Call when the note gets another text.
  void forget() => _last = null;

  /// Call when the note closes. The last edit can still be taken out of what
  /// was saved.
  void close() {
    _last?._closedAs = _controller.document.toDelta();
    _last = null;
  }

  bool _undo(UndoableEdit edit) {
    if (_last != edit) return false;
    _last = null;
    final history = _controller.document.history;
    final inverse = edit._inverse;
    if (edit._since.isNotEmpty || history.stack.undo.length != edit._steps) {
      _controller.ownUndoStep(() {
        _compose(inverse);
        return true;
      });
      return true;
    }
    history.ignoreChange = true;
    _compose(inverse);
    history
      ..ignoreChange = false
      ..lastRecorded = 0;
    history.stack.undo.removeLast();
    history.stack.redo.add(edit._change);
    return true;
  }
}

/// An edit made from outside the text, for a snackbar's Undo.
class UndoableEdit {
  UndoableEdit._(this._edits, this.count, this._change, this._before);

  final UndoableEdits _edits;

  final int count;

  final Delta _change;
  final Delta _before;
  late final int _steps;
  Delta _since = Delta();
  bool _hasSeenOwnChange = false;
  Delta? _closedAs;

  Delta get _inverse {
    final after = _before.compose(_change);
    final text = _textOf(_before);
    final hasTypedInEmptiedNote =
        _textOf(after) == '\n' &&
        text != '\n' &&
        _textOf(after.compose(_since)) != '\n';
    if (hasTypedInEmptiedNote) {
      final item = after.toList().last.attributes ?? const {};
      final restore = Delta()..insert('\n', item.isEmpty ? null : item);
      _before.slice(0, text.length - 1).toList().forEach(restore.push);
      restore.retain(1, {
        for (final key in item.keys) key: null,
        ...?_before.toList().last.attributes,
      });
      return _transformLines(_since, restore);
    }
    return _transformLines(_since, _change.invert(_before));
  }

  /// False once the note is closed or the edit was undone in the text.
  bool undo() => _edits._undo(this);

  /// Null when the note changed after it was closed.
  String? undoneContent(String? content) {
    final closedAs = _closedAs;
    if (closedAs == null) return null;
    try {
      final saved = Document.fromJson(decodeNoteOps(content)).toDelta();
      if (saved != closedAs) return null;
    } catch (_) {
      return null;
    }
    return jsonEncode({'ops': closedAs.compose(_inverse).toJson()});
  }
}

String _textOf(Delta document) => [
  for (final op in document.toList())
    if (op.data case final String text) text else '\ufffc',
].join();

/// Moves each insert of [change] past [since]; one starting with a line
/// break goes after what was typed at its place.
Delta _transformLines(Delta since, Delta change) {
  var result = Delta();
  var position = 0;
  final ops = change.toList();
  for (var i = 0; i < ops.length;) {
    final op = ops[i];
    if (op.isRetain && op.isPlain) {
      position += op.length!;
      i++;
      continue;
    }
    final part = Delta();
    if (position > 0) part.retain(position);
    var isTypedFirst = false;
    if (op.isInsert) {
      isTypedFirst = op.data is String && (op.data! as String).startsWith('\n');
      for (; i < ops.length && ops[i].isInsert; i++) {
        part.push(ops[i]);
        position += ops[i].length!;
      }
    } else {
      part.push(op);
      if (op.isRetain) position += op.length!;
      i++;
    }
    result = result.compose(since.transform(part, isTypedFirst));
    since = part.transform(since, !isTypedFirst);
  }
  return result;
}
