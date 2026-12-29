import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter_quill/flutter_quill.dart';
// ignore: experimental_member_use
import 'package:flutter_quill/internal.dart' show InsertRule;

/// Quill gives text typed in an empty line the styles of the last line above
/// that has text.
class PlainEmptyLineRule extends InsertRule {
  const PlainEmptyLineRule();

  @override
  Delta? applyRule(
    Document document,
    int index, {
    int? len,
    Object? data,
    Attribute? attribute,
  }) {
    if (data is! String || data.contains('\n') || (len ?? 0) > 0) return null;
    final line = document.queryChild(index).node;
    if (line is! Line || line.length > 1) return null;
    return Delta()
      ..retain(index)
      ..insert(data);
  }
}
