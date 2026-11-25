import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../domain/widget_check.dart';

/// The folder the app shares with its home screen widgets: an App Group
/// folder on the iPhone, the app's files folder on Android.
class WidgetStore {
  @visibleForTesting
  WidgetStore(this.folder);

  final Directory folder;

  static const _channel = MethodChannel('anchor/widgets');
  static VoidCallback? _onActions;

  static Future<WidgetStore?> find() async {
    final path = await _channel.invokeMethod<String>('folder');
    return path == null ? null : WidgetStore(Directory(path));
  }

  /// Android calls this when a widget saved a tick while the app runs.
  static void listen(VoidCallback? onActions) {
    _onActions = onActions;
    _channel.setMethodCallHandler(
      onActions == null
          ? null
          : (call) async {
              if (call.method == 'actionsChanged') _onActions?.call();
            },
    );
  }

  /// Redraws every placed widget from the snapshot.
  static Future<void> reload() => _channel.invokeMethod('reload');

  /// The link a widget opened before the app listened for links, once (iPhone).
  static Future<Uri?> takeLink() async {
    try {
      final link = await _channel.invokeMethod<String>('takeLink');
      return link == null ? null : Uri.tryParse(link);
    } on PlatformException {
      return null;
    }
  }

  File get snapshotFile => File(p.join(folder.path, 'snapshot.json'));

  Directory get _actionsFolder => Directory(p.join(folder.path, 'actions'));

  /// Widgets may read while this writes, so they only ever see a whole file.
  Future<void> writeSnapshot(String json) async {
    await folder.create(recursive: true);
    final temporary = File(p.join(folder.path, '.snapshot.app.tmp'));
    await temporary.writeAsString(json, flush: true);
    await temporary.rename(snapshotFile.path);
  }

  /// Oldest first; files that can't be read are deleted.
  Future<List<({File file, WidgetCheckAction action})>> pendingActions() async {
    final folder = _actionsFolder;
    if (!await folder.exists()) return const [];
    final files =
        await folder
              .list()
              .where((entry) => entry is File && entry.path.endsWith('.json'))
              .cast<File>()
              .toList()
          ..sort((a, b) => p.basename(a.path).compareTo(p.basename(b.path)));
    final pending = <({File file, WidgetCheckAction action})>[];
    for (final file in files) {
      WidgetCheckAction? action;
      try {
        action = WidgetCheckAction.fromJson(
          jsonDecode(await file.readAsString()),
        );
      } on FormatException {
        action = null;
      } on FileSystemException {
        continue;
      }
      if (action == null) {
        await deleteAction(file);
      } else {
        pending.add((file: file, action: action));
      }
    }
    return pending;
  }

  Future<void> deleteAction(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}
