import 'package:anchor/features/notes/presentation/editor/editor_link.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

QuillController typed(List<Map<String, dynamic>> ops) {
  final document = Document.fromJson(ops);
  final controller = QuillController(
    document: document,
    selection: TextSelection.collapsed(offset: document.length - 1),
  );
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  group('linkTypedAddress', () {
    test('links an address typed in plain text', () {
      final controller = typed([
        {'insert': 'see www.example.com \n'},
      ]);

      expect(controller.linkTypedAddress(19), isTrue);
      expect(
        controller.document.toDelta().toJson()[1]['attributes'],
        containsPair('link', 'https://www.example.com'),
      );
    });

    test('leaves an address in inline code as text', () {
      final controller = typed([
        {'insert': 'see '},
        {
          'insert': 'www.example.com ',
          'attributes': {'code': true},
        },
        {'insert': '\n'},
      ]);

      expect(controller.linkTypedAddress(19), isFalse);
    });
  });
}
