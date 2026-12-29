import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter_quill/flutter_quill.dart';
// ignore: experimental_member_use
import 'package:flutter_quill/internal.dart'
    show
        AutoExitBlockRule,
        CatchAllInsertRule,
        InsertRule,
        PreserveBlockStyleOnInsertRule,
        PreserveInlineStylesRule,
        PreserveLineStyleOnSplitRule,
        ResetLineFormatOnNewLineRule;

import 'leave_empty_list_item_rule.dart';
import 'plain_empty_line_rule.dart';
import 'preserve_highlight_rule.dart';

/// Quill's insert rules for text without the two that link http addresses
/// letter by letter, and with Anchor's own. Custom rules are shared by every
/// document and run first.
///
/// A keyboard can send the word it corrects at Enter together with the line
/// break. Quill's rules for Enter only know a break alone.
class PlainInsertRule extends InsertRule {
  const PlainInsertRule();

  static const List<InsertRule> _rules = [
    LeaveEmptyListItemRule(),
    AutoExitBlockRule(),
    PreserveBlockStyleOnInsertRule(),
    PreserveLineStyleOnSplitRule(),
    ResetLineFormatOnNewLineRule(),
    PlainEmptyLineRule(),
    PreserveHighlightRule(),
    PreserveInlineStylesRule(),
    CatchAllInsertRule(),
  ];

  @override
  Delta? applyRule(
    Document document,
    int index, {
    int? len,
    Object? data,
    Attribute? attribute,
  }) {
    if (data is! String) return null;
    final replaced = len ?? 0;
    final lineBreak = data.length - 1;
    if (lineBreak > 0 &&
        data.indexOf('\n') == lineBreak &&
        _hasTextBefore(document, index + replaced, replaced)) {
      final words = _apply(
        document,
        index,
        replaced,
        data.substring(0, lineBreak),
      );
      final enter = _apply(document, index + replaced, 0, '\n');
      return words.compose(words.transform(enter, true));
    }
    return _apply(document, index, replaced, data);
  }

  bool _hasTextBefore(Document document, int index, int replaced) {
    final offset = document.queryChild(index).offset;
    return offset > 0 && offset >= replaced;
  }

  /// The last rule takes any text.
  Delta _apply(Document document, int index, int replaced, String text) =>
      _rules
          .map((rule) => rule.apply(document, index, len: replaced, data: text))
          .nonNulls
          .first;
}
