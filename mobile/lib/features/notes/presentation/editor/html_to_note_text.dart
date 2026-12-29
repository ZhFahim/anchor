import 'dart:math' as math;

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter_quill/flutter_quill.dart' show Attribute;
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart' as html_parser;

import '../../../../core/links/link_utils.dart';
import '../../../../core/theme/tokens/anchor_tokens.dart';
import '../../domain/note_blocks.dart';
import 'editor_format.dart';

const _maxHeading = 3;

/// A whole line ends in a line break that holds the line's kind; text copied
/// from inside a line has no break at its end.
///
/// Must match html-to-note-text.ts on the web.
Delta htmlToNoteText(String html) {
  final isExact = isAnchorCopy(html);
  final text = _NoteText(isExact: isExact);
  final body = html_parser.parse(html).body;
  if (body != null) _HtmlReader(text, isExact: isExact).read(body);
  return text.toDelta();
}

/// Must match `COPY_MARK` on the web.
bool isAnchorCopy(String html) => html.contains('data-anchor-copy');

/// Copied HTML can nest too deep for recursion.
class _HtmlReader {
  _HtmlReader(this._text, {required this.isExact});

  final _NoteText _text;

  final bool isExact;

  void read(dom.Element body) {
    final open = [_Frame(body.nodes, const _TextStyle())];
    while (open.isNotEmpty) {
      final frame = open.last;
      if (frame.next == frame.nodes.length) {
        open.removeLast();
        if (frame.endsLine) _endLineOf(frame);
        if (frame.cellOf case final row?) _text.endCell(row);
        if (frame.row case final row?) _text.endRow(row);
        continue;
      }
      final node = frame.nodes[frame.next++];
      if (node is dom.Text) {
        _readText(node.data, frame);
      } else if (node is dom.Element) {
        final child = _enter(node, frame);
        if (child != null) open.add(child);
      }
    }
  }

  _Frame? _enter(dom.Element element, _Frame parent) {
    final tag = element.localName ?? '';
    if (_leftOut.contains(tag) || element.attributes.containsKey('hidden')) {
      return null;
    }
    final css = _declarations(element.attributes['style']);
    final display = css['display'];
    if (display == 'none' || css['visibility'] == 'hidden') return null;
    switch (tag) {
      case 'br':
        // Chrome ends a copy that reaches a line's end with this one.
        if (!element.classes.contains('Apple-interchange-newline')) {
          _text.endLine(parent.kind);
          parent.needsLine = false;
        }
        return null;
      case 'hr':
        _text.endLineIfOpen(parent.kind);
        return null;
      case 'input':
        _readCheckbox(element, parent.kind);
        return null;
    }

    var kind = parent.kind;
    var list = parent.list;
    var listDepth = parent.listDepth;
    final wordList = css['mso-list'];
    switch (tag) {
      case 'h1' || 'h2' || 'h3' || 'h4' || 'h5' || 'h6':
        final level = int.parse(tag.substring(1));
        kind = _LineKind.heading(math.min(level, _maxHeading));
      case 'blockquote':
        kind = _LineKind.quote();
      case 'pre':
        kind = _LineKind.code();
      case _ when _lists.contains(tag):
        listDepth++;
        list = _listOf(tag, element);
      case 'li':
        kind = _LineKind.list(
          _itemListOf(element) ?? list ?? Attribute.ul.value!,
          _itemIndent(element, listDepth),
        );
      case 'p' || 'div' when wordList != null && wordList != 'ignore':
        final level = _wordLevel.firstMatch(wordList)?.group(1);
        kind = _LineKind.list(
          Attribute.ul.value!,
          ((int.tryParse(level ?? '') ?? 1) - 1).clamp(0, maxListIndent),
        );
    }

    final isBlock = _blocks.contains(tag) || _blockDisplays.contains(display);
    if (isBlock) _endLineOf(parent);
    final isCell = tag == 'td' || tag == 'th';
    if (isCell) parent.row?.firstCellLine = _text.lineCount;
    return _Frame(
      _tableParts.contains(tag) ? element.children : element.nodes,
      _cssStyle(css, _tagStyle(tag, element, parent.style)),
      kind: kind,
      list: list,
      listDepth: listDepth,
      endsLine: isBlock,
      isListMarker: parent.isListMarker || wordList == 'ignore',
      row: tag == 'tr' ? _Row(kind) : null,
      cellOf: isCell ? parent.row : null,
      needsLine:
          isExact && _anchorLines.contains(tag) && !_isListWrapper(element),
    );
  }

  void _endLineOf(_Frame frame) {
    if (frame.needsLine) {
      _text.endLine(frame.kind);
    } else {
      _text.endLineIfOpen(frame.kind);
    }
    frame.needsLine = false;
  }

  /// The web puts an item that is deeper than its list inside items with no
  /// text.
  bool _isListWrapper(dom.Element element) {
    final first = element.firstChild;
    return element.localName == 'li' &&
        !element.attributes.containsKey('data-list') &&
        element.previousElementSibling == null &&
        first is dom.Element &&
        _lists.contains(first.localName);
  }

  void _readText(String data, _Frame frame) {
    final kind = frame.kind;
    if (frame.isListMarker) {
      kind?.readMarker(data);
      return;
    }
    if (kind != null && !kind.hasText && data.trim().isNotEmpty) {
      kind.hasText = true;
    }
    if (kind != null && kind.isCode) {
      _addLines(data, kind, (line) => _text.addKept(line, null));
      return;
    }
    final style = frame.style;
    final attributes = style.attributes(
      hidesBold: !isExact && kind?.heading != null,
    );
    if (!style.keepsBreaks) {
      _text.addCollapsed(data, attributes);
    } else if (style.keepsSpaces) {
      _addLines(
        data,
        kind,
        (line) => _text.addKept(line.replaceAll('\t', '  '), attributes),
      );
    } else {
      _addLines(data, kind, (line) => _text.addCollapsed(line, attributes));
    }
  }

  void _addLines(String data, _LineKind? kind, void Function(String) add) {
    final lines = data.replaceAll(_lineEnd, '\n').split('\n');
    for (final (index, line) in lines.indexed) {
      if (index > 0) _text.endLine(kind);
      if (line.isNotEmpty) add(line);
    }
  }

  void _readCheckbox(dom.Element input, _LineKind? kind) {
    if (input.attributes['type']?.toLowerCase() != 'checkbox') return;
    if (kind == null || kind.list == null || kind.hasText) return;
    kind.list = input.attributes.containsKey('checked')
        ? Attribute.checked.value
        : Attribute.unchecked.value;
  }

  _TextStyle _tagStyle(String tag, dom.Element element, _TextStyle style) {
    final tagged = switch (tag) {
      'b' || 'strong' => style.copyWith(isBold: true),
      'i' || 'em' || 'cite' || 'dfn' || 'var' => style.copyWith(isItalic: true),
      'u' || 'ins' => style.copyWith(isUnderlined: true),
      's' || 'strike' || 'del' => style.copyWith(isStruck: true),
      'code' || 'kbd' || 'samp' || 'tt' => style.copyWith(isCode: true),
      'a' => style.copyWith(link: _linkOf(element.attributes['href'])),
      'pre' => style.copyWith(keepsSpaces: true, keepsBreaks: true),
      _ => style,
    };
    final highlight = element.attributes['data-hl'];
    return AnchorTokens.highlightNames.contains(highlight)
        ? tagged.copyWith(highlight: highlight)
        : tagged;
  }

  _TextStyle _cssStyle(Map<String, String> css, _TextStyle style) {
    if (css.isEmpty) return style;
    var styled = style;
    final weight = css['font-weight'];
    if (weight != null) {
      final number = double.tryParse(weight);
      if (weight == 'bold' ||
          weight == 'bolder' ||
          (number != null && number >= 600)) {
        styled = styled.copyWith(isBold: true);
      } else if (weight == 'normal' || weight == 'lighter' || number != null) {
        styled = styled.copyWith(isBold: false);
      }
    }
    final slant = css['font-style'];
    if (slant != null) {
      if (slant.startsWith('italic') || slant.startsWith('oblique')) {
        styled = styled.copyWith(isItalic: true);
      } else if (slant == 'normal') {
        styled = styled.copyWith(isItalic: false);
      }
    }
    final lines =
        '${css['text-decoration'] ?? ''} ${css['text-decoration-line'] ?? ''}';
    if (lines.contains('underline')) {
      styled = styled.copyWith(isUnderlined: true);
    }
    if (lines.contains('line-through')) {
      styled = styled.copyWith(isStruck: true);
    }
    return switch (css['white-space'] ?? css['white-space-collapse']) {
      'pre' ||
      'pre-wrap' ||
      'break-spaces' ||
      'preserve' => styled.copyWith(keepsSpaces: true, keepsBreaks: true),
      'pre-line' || 'preserve-breaks' => styled.copyWith(
        keepsSpaces: false,
        keepsBreaks: true,
      ),
      'normal' ||
      'nowrap' ||
      'collapse' => styled.copyWith(keepsSpaces: false, keepsBreaks: false),
      _ => styled,
    };
  }

  String? _linkOf(String? href) {
    final address = href?.trim().replaceAll(_whitespace, '%20') ?? '';
    // A note can hold an address without its scheme, like "example.com".
    if (isExact) return isLikelyUrl(address) ? address : null;
    return isFullUrl(address) ? normalizeUrl(address) : null;
  }

  /// Quill 1 marks a checklist on the list.
  String _listOf(String tag, dom.Element list) =>
      switch (list.attributes['data-checked']) {
        'true' => Attribute.checked.value!,
        'false' => Attribute.unchecked.value!,
        _ => tag == 'ol' ? Attribute.ol.value! : Attribute.ul.value!,
      };

  String? _itemListOf(dom.Element item) {
    final attributes = item.attributes;
    final named = attributes['data-list'];
    if (_listKinds.contains(named)) return named;
    final checked =
        attributes['data-checked'] ??
        (attributes['role'] == 'checkbox' ? attributes['aria-checked'] : null);
    return switch (checked) {
      'true' => Attribute.checked.value,
      'false' => Attribute.unchecked.value,
      _ => null,
    };
  }

  int _itemIndent(dom.Element item, int listDepth) {
    final classIndent = _quillIndent.firstMatch(item.className)?.group(1);
    final indent =
        math.max(listDepth - 1, 0) + (int.tryParse(classIndent ?? '') ?? 0);
    return indent.clamp(0, maxListIndent);
  }
}

class _Frame {
  _Frame(
    this.nodes,
    this.style, {
    this.kind,
    this.list,
    this.listDepth = 0,
    this.endsLine = false,
    this.isListMarker = false,
    this.row,
    this.cellOf,
    this.needsLine = false,
  });

  final List<dom.Node> nodes;
  int next = 0;

  final _TextStyle style;

  /// Null for plain lines.
  final _LineKind? kind;

  final String? list;

  final int listDepth;

  final bool endsLine;

  final bool isListMarker;

  final _Row? row;

  final _Row? cellOf;

  bool needsLine;
}

class _Row {
  _Row(this.kind);

  final _LineKind? kind;
  var runs = <_Run>[];

  int tabs = 0;

  int firstCellLine = 0;
}

class _LineKind {
  _LineKind.heading(int this.heading)
    : list = null,
      indent = 0,
      isQuote = false,
      isCode = false;

  _LineKind.list(String this.list, this.indent)
    : heading = null,
      isQuote = false,
      isCode = false;

  _LineKind.quote()
    : heading = null,
      list = null,
      indent = 0,
      isQuote = true,
      isCode = false;

  _LineKind.code()
    : heading = null,
      list = null,
      indent = 0,
      isQuote = false,
      isCode = true;

  final int? heading;
  String? list;
  final int indent;
  final bool isQuote;
  final bool isCode;

  bool hasText = false;

  /// Word writes "1." or "a)" before a numbered paragraph and a symbol before
  /// a bulleted one.
  void readMarker(String marker) {
    if (list != null && _numberMarker.hasMatch(marker.trim())) {
      list = Attribute.ol.value;
    }
  }

  Map<String, dynamic> get attributes => {
    if (heading != null) Attribute.header.key: heading,
    if (list != null) Attribute.list.key: list,
    if (list != null && indent > 0) Attribute.indent.key: indent,
    if (isQuote) Attribute.blockQuote.key: true,
    if (isCode) Attribute.codeBlock.key: true,
  };
}

class _TextStyle {
  const _TextStyle({
    this.isBold = false,
    this.isItalic = false,
    this.isUnderlined = false,
    this.isStruck = false,
    this.isCode = false,
    this.link,
    this.highlight,
    this.keepsSpaces = false,
    this.keepsBreaks = false,
  });

  final bool isBold;
  final bool isItalic;
  final bool isUnderlined;
  final bool isStruck;
  final bool isCode;
  final String? link;
  final String? highlight;
  final bool keepsSpaces;
  final bool keepsBreaks;

  _TextStyle copyWith({
    bool? isBold,
    bool? isItalic,
    bool? isUnderlined,
    bool? isStruck,
    bool? isCode,
    String? link,
    String? highlight,
    bool? keepsSpaces,
    bool? keepsBreaks,
  }) => _TextStyle(
    isBold: isBold ?? this.isBold,
    isItalic: isItalic ?? this.isItalic,
    isUnderlined: isUnderlined ?? this.isUnderlined,
    isStruck: isStruck ?? this.isStruck,
    isCode: isCode ?? this.isCode,
    link: link ?? this.link,
    highlight: highlight ?? this.highlight,
    keepsSpaces: keepsSpaces ?? this.keepsSpaces,
    keepsBreaks: keepsBreaks ?? this.keepsBreaks,
  );

  Map<String, dynamic>? attributes({required bool hidesBold}) {
    final attributes = <String, dynamic>{
      if (isBold && !hidesBold) Attribute.bold.key: true,
      if (isItalic) Attribute.italic.key: true,
      if (isUnderlined && link == null) Attribute.underline.key: true,
      if (isStruck) Attribute.strikeThrough.key: true,
      if (isCode) Attribute.inlineCode.key: true,
      if (link != null) Attribute.link.key: link,
      if (highlight != null) highlightKey: highlight,
    };
    return attributes.isEmpty ? null : attributes;
  }
}

/// Collapses spaces and line breaks as a browser does.
class _NoteText {
  _NoteText({required this.isExact});

  /// Keeps tabs, spaces at the end of a line, and the empty lines before and
  /// after the text.
  final bool isExact;

  final _lines = <_Line>[];
  var _runs = <_Run>[];

  _Space? _space;

  bool _isAtStart = true;

  int get lineCount => _lines.length;

  void addCollapsed(String text, Map<String, dynamic>? attributes) {
    var kept = StringBuffer();
    void write(int unit) {
      final space = _space;
      _space = null;
      if (space != null && space.isWritten) {
        if (identical(space.attributes, attributes)) {
          kept.writeCharCode(_plainSpace);
        } else {
          _add(kept.toString(), attributes);
          kept = StringBuffer();
          _runs.add(_Run(' ', space.attributes));
        }
      }
      kept.writeCharCode(unit);
    }

    for (final unit in text.codeUnits) {
      switch (unit) {
        case _tab when isExact:
          write(unit);
        case _plainSpace || _tab || _lineFeed || _carriageReturn || _formFeed:
          final hasText = _runs.isNotEmpty || kept.isNotEmpty;
          if (hasText || _isAtStart) {
            _space ??= _Space(attributes, isLeading: !hasText);
            if (unit != _plainSpace && unit != _tab) _space!.hasBreak = true;
          }
        case _zeroWidthSpace || _byteOrderMark:
          break;
        case _noBreakSpace:
          write(_plainSpace);
        default:
          write(unit);
      }
    }
    _add(kept.toString(), attributes);
  }

  /// [text] has no line break.
  void addKept(String text, Map<String, dynamic>? attributes) {
    final space = _space;
    _space = null;
    if (space != null && space.isWritten) {
      _runs.add(_Run(' ', space.attributes));
    }
    _add(text.replaceAll(_unseen, '').replaceAll('\u00a0', ' '), attributes);
  }

  void _add(String text, Map<String, dynamic>? attributes) {
    if (text.isNotEmpty) _runs.add(_Run(text, attributes));
  }

  void endLine(_LineKind? kind) {
    _isAtStart = false;
    _space = null;
    if (!isExact && !(kind?.isCode ?? false)) _trimEnd();
    _lines.add(_Line(_runs, kind));
    _runs = [];
  }

  void endLineIfOpen(_LineKind? kind) {
    if (_runs.isEmpty) {
      _isAtStart = false;
      _space = null;
    } else {
      endLine(kind);
    }
  }

  void endCell(_Row row) {
    final cell = _lines.sublist(row.firstCellLine);
    if (cell.length > 1 || cell.any((line) => line.kind != row.kind)) {
      if (row.runs.isNotEmpty) {
        _lines.insert(row.firstCellLine, _Line(row.runs, row.kind));
      }
      row.runs = [];
      row.tabs = 0;
      return;
    }
    _lines.length = row.firstCellLine;
    final runs = cell.isEmpty ? const <_Run>[] : cell.single.runs;
    if (runs.isNotEmpty) {
      if (row.tabs > 0) row.runs.add(_Run('\t' * row.tabs, null));
      row.runs.addAll(runs);
      row.tabs = 0;
    }
    if (row.runs.isNotEmpty) row.tabs++;
  }

  void endRow(_Row row) {
    if (row.runs.isNotEmpty) _lines.add(_Line(row.runs, row.kind));
  }

  void _trimEnd() {
    while (_runs.isNotEmpty) {
      final last = _runs.last;
      final trimmed = last.text.replaceFirst(_spacesAtEnd, '');
      if (trimmed.isNotEmpty) {
        last.text = trimmed;
        return;
      }
      _runs.removeLast();
    }
  }

  Delta toDelta() {
    final space = _space;
    if (_runs.isNotEmpty && space != null && !space.hasBreak) {
      _runs.add(_Run(' ', space.attributes));
    }
    final firstWithText = isExact
        ? 0
        : _lines.indexWhere((line) => line.runs.isNotEmpty);
    final first = firstWithText < 0 ? _lines.length : firstWithText;
    final last = isExact || _runs.isNotEmpty
        ? _lines.length - 1
        : _lines.lastIndexWhere((line) => line.runs.isNotEmpty);
    final text = Delta();
    for (var index = first; index <= last; index++) {
      final line = _lines[index];
      for (final run in line.runs) {
        text.insert(run.text, run.attributes);
      }
      text.insert('\n', line.attributes);
    }
    for (final run in _runs) {
      text.insert(run.text, run.attributes);
    }
    return text;
  }
}

class _Line {
  _Line(this.runs, this.kind) : attributes = kind?.attributes;

  final List<_Run> runs;
  final _LineKind? kind;
  final Map<String, dynamic>? attributes;
}

class _Run {
  _Run(this.text, this.attributes);

  String text;
  final Map<String, dynamic>? attributes;
}

class _Space {
  _Space(this.attributes, {required this.isLeading});

  final Map<String, dynamic>? attributes;

  final bool isLeading;

  bool hasBreak = false;

  bool get isWritten => !(isLeading && hasBreak);
}

Map<String, String> _declarations(String? style) {
  if (style == null || style.isEmpty) return const {};
  final declarations = <String, String>{};
  for (final declaration in style.split(';')) {
    final colon = declaration.indexOf(':');
    if (colon <= 0) continue;
    declarations[declaration
        .substring(0, colon)
        .trim()
        .toLowerCase()] = declaration
        .substring(colon + 1)
        .replaceFirst(_important, '')
        .trim()
        .toLowerCase();
  }
  return declarations;
}

const _plainSpace = 0x20;
const _tab = 0x09;
const _lineFeed = 0x0a;
const _formFeed = 0x0c;
const _carriageReturn = 0x0d;
const _noBreakSpace = 0xa0;
const _zeroWidthSpace = 0x200b;
const _byteOrderMark = 0xfeff;

final _whitespace = RegExp(r'\s');
final _unseen = RegExp('[\u200b\ufeff]');
final _spacesAtEnd = RegExp(r'[ \t]+$');
final _lineEnd = RegExp(r'\r\n?');
final _important = RegExp(r'!\s*important', caseSensitive: false);
final _wordLevel = RegExp(r'level(\d+)');
final _quillIndent = RegExp(r'\bql-indent-(\d+)\b');
final _numberMarker = RegExp(r'^(\d+|[a-zA-Z]|[ivxlcdmIVXLCDM]+)[.)]$');

final _listKinds = [
  Attribute.ul.value,
  Attribute.ol.value,
  Attribute.checked.value,
  Attribute.unchecked.value,
];

const _lists = {'ul', 'ol', 'menu', 'dir'};

const _anchorLines = {'p', 'h1', 'h2', 'h3', 'li', 'blockquote'};

const _leftOut = {
  'script',
  'style',
  'noscript',
  'template',
  'head',
  'title',
  'meta',
  'link',
  'base',
  'iframe',
  'frame',
  'frameset',
  'object',
  'embed',
  'applet',
  'param',
  'video',
  'audio',
  'source',
  'track',
  'canvas',
  'svg',
  'math',
  'img',
  'picture',
  'map',
  'area',
  'select',
  'option',
  'optgroup',
  'datalist',
  'textarea',
  'rt',
  'rp',
  'colgroup',
  'col',
};

const _blocks = {
  'address',
  'article',
  'aside',
  'blockquote',
  'caption',
  'center',
  'dd',
  'details',
  'dialog',
  'dir',
  'div',
  'dl',
  'dt',
  'fieldset',
  'figcaption',
  'figure',
  'footer',
  'form',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'header',
  'hgroup',
  'legend',
  'li',
  'main',
  'menu',
  'nav',
  'ol',
  'p',
  'pre',
  'section',
  'summary',
  'table',
  'tbody',
  'td',
  'tfoot',
  'th',
  'thead',
  'tr',
  'ul',
};

/// Text right inside these is only the spaces between their tags.
const _tableParts = {'table', 'thead', 'tbody', 'tfoot', 'tr'};

const _blockDisplays = {
  'block',
  'flex',
  'grid',
  'list-item',
  'table',
  'table-row',
  'flow-root',
};
