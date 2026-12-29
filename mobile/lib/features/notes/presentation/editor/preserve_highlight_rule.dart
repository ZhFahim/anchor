import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter_quill/flutter_quill.dart';
// ignore: experimental_member_use
import 'package:flutter_quill/internal.dart'
    show InsertRule, PreserveInlineStylesRule;

import 'editor_format.dart';

/// [PreserveInlineStylesRule] knows only Quill's own formats.
class PreserveHighlightRule extends InsertRule {
  const PreserveHighlightRule();

  @override
  Delta? applyRule(
    Document document,
    int index, {
    int? len,
    Object? data,
    Attribute? attribute,
  }) {
    if (data is! String || data.contains('\n')) return null;
    final replaced = len ?? 0;
    final highlight = _highlightAt(document, index, isTyped: replaced == 0);
    if (highlight == null) return null;
    final styled = const PreserveInlineStylesRule()
        .apply(document, index, len: len, data: data)
        ?.last
        .attributes;
    return Delta()
      ..retain(index + replaced)
      ..insert(data, {...?styled, highlightKey: highlight});
  }

  String? _highlightAt(Document document, int index, {required bool isTyped}) {
    final found = document.queryChild(index);
    final line = found.node;
    if (line is! Line) return null;
    final from = isTyped && found.offset > 0 ? found.offset - 1 : found.offset;
    if (from >= line.length - 1) return null;
    return line.collectStyle(from, 1).highlight;
  }
}
