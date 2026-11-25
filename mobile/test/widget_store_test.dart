import 'dart:convert';
import 'dart:io';

import 'package:anchor/features/home_widget/data/widget_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory folder;
  late WidgetStore store;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('anchor-widgets');
    store = WidgetStore(folder);
  });

  tearDown(() => folder.deleteSync(recursive: true));

  File action(String name, String text) =>
      File(p.join(folder.path, 'actions', name))
        ..createSync(recursive: true)
        ..writeAsStringSync(text);

  String tick(String text) => jsonEncode({
    'type': 'check',
    'noteId': 'n1',
    'index': 0,
    'text': text,
    'done': true,
  });

  test(
    'gives the ticks oldest first and deletes the ones it cannot read',
    () async {
      action('200-b.json', tick('Eggs'));
      action('100-a.json', tick('Milk'));
      final broken = action('150-c.json', '{not json');
      action('.300-d.json.widget.tmp', tick('Half written'));

      final pending = await store.pendingActions();

      expect(pending.map((item) => item.action.text), ['Milk', 'Eggs']);
      expect(broken.existsSync(), isFalse);
    },
  );

  test('has nothing to give before any widget saved a tick', () async {
    expect(await store.pendingActions(), isEmpty);
  });

  test('writes the snapshot whole, through a file of its own', () async {
    await store.writeSnapshot('{"version":1}');

    expect(store.snapshotFile.readAsStringSync(), '{"version":1}');
    expect(folder.listSync().map((entry) => p.basename(entry.path)), [
      'snapshot.json',
    ]);
  });
}
