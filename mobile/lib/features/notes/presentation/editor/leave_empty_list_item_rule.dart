import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter_quill/flutter_quill.dart';
// ignore: experimental_member_use
import 'package:flutter_quill/internal.dart' show InsertRule;

class LeaveEmptyListItemRule extends InsertRule {
  const LeaveEmptyListItemRule();

  @override
  Delta? applyRule(
    Document document,
    int index, {
    int? len,
    Object? data,
    Attribute? attribute,
  }) {
    if (data != '\n' || (len ?? 0) > 0) return null;
    final line = document.queryChild(index).node;
    if (line is! Line || line.length > 1) return null;
    final attributes = line.style.attributes;
    if (!attributes.containsKey(Attribute.list.key)) return null;
    final indent = attributes[Attribute.indent.key]?.value;
    final level = indent is int ? indent : 0;
    return Delta()
      ..retain(index)
      ..retain(1, {
        if (level > 0)
          Attribute.indent.key: level > 1 ? level - 1 : null
        else
          Attribute.list.key: null,
      });
  }
}
