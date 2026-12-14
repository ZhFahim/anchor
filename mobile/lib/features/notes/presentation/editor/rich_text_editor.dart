import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/motion/haptics.dart';
import '../../../../core/motion/springs.dart';
import '../../../../core/theme/context_extensions.dart';
import '../../../../core/theme/tokens/anchor_tokens.dart';
import '../../../../l10n/l10n.dart';
import '../../domain/note_blocks.dart';
import 'block_spacing.dart';
import 'checklist_drag_controller.dart';
import 'checklist_drag_overlay.dart';
import 'checklist_fold.dart';
import 'checklist_lines.dart';
import 'checklist_sorter.dart';
import 'document_lines.dart';
import 'editor_format.dart';
import 'editor_link.dart';
import 'editor_palette.dart';
import 'editor_styles.dart';
import 'editor_text_menu.dart';
import 'highlight_underlay.dart';
import 'line_kind.dart';
import 'list_markers.dart';
import 'markdown_shortcuts.dart';
import 'plain_insert_rule.dart';
import 'slash_hint.dart';

/// Doesn't scroll by itself; the note page scrolls it.
class RichTextEditor extends StatefulWidget {
  const RichTextEditor({
    super.key,
    this.initialContent,
    this.contentVersion = 0,
    this.onChanged,
    this.onEditingChanged,
    this.canEdit = true,
    required this.focusNode,
    this.sortChecklistItems = true,
    required this.scrollController,
    required this.palette,
    this.onLinkTap,
    this.bottomInset = 80, // off-scale: room under the text when not given
    this.onReadOnlyTap,
    this.onSelectionChanged,
    this.hasSlashHint = false,
    this.onBlankChanged,
    this.onBackspaceAtStart,
    this.isCheckedFolded = false,
    this.onCheckedFoldChanged,
    this.visibleArea,
  });

  final String? initialContent;

  /// A new value loads [initialContent] again, even when its text is unchanged.
  final int contentVersion;

  /// Fires when the document changes, not when only the selection moves.
  final VoidCallback? onChanged;
  final ValueChanged<bool>? onEditingChanged;
  final bool canEdit;
  final FocusNode focusNode;
  final bool sortChecklistItems;
  final ScrollController scrollController;
  final EditorPalette palette;

  /// A tap or long-press on a link.
  final ValueChanged<EditorLink>? onLinkTap;

  final double bottomInset;

  final VoidCallback? onReadOnlyTap;

  final ValueChanged<TextSelection>? onSelectionChanged;

  final bool hasSlashHint;

  final ValueChanged<bool>? onBlankChanged;

  /// Gets the first line's words, already taken out of the note.
  final ValueChanged<String>? onBackspaceAtStart;

  final bool isCheckedFolded;

  final ValueChanged<bool>? onCheckedFoldChanged;

  /// In global coordinates; null falls back to the scroll view's edges.
  final Rect? Function()? visibleArea;

  @override
  State<RichTextEditor> createState() => RichTextEditorState();
}

class RichTextEditorState extends State<RichTextEditor>
    with TickerProviderStateMixin {
  late QuillController _controller;
  late final ChecklistSorter _sorter;
  late final ChecklistDragController _drag;
  StreamSubscription<DocChange>? _onChangedSub;
  final GlobalKey<EditorState> _editorKey = GlobalKey<EditorState>();
  late final EditorMenuReopener _menuReopener;
  final GlobalKey _stackKey = GlobalKey();
  final ValueNotifier<int> _paintTick = ValueNotifier(0);
  final ValueNotifier<String?> _slashQuery = ValueNotifier(null);

  int? _typedSlashOffset;
  late TextSelection _selection;
  bool _isEditing = false;
  bool _consumeEditorTapUp = false;
  bool _isApplying = false;
  late bool _isBlank;
  SlashHint? _slashHint;

  final Map<Line, Timer> _justCheckedTimers = {};
  final OverlayPortalController _ghost = OverlayPortalController();
  final ListMarkerCache _markers = ListMarkerCache();
  ListLines _lists = ListLines.empty;
  late bool _isFolded = widget.isCheckedFolded;
  UndoableEdit? _undoable;

  /// Quill keeps this much under the caret on its own.
  static const double _caretMargin = AnchorTokens.space8;

  late final AnimationController _caretScroll = AnimationController.unbounded(
    vsync: this,
  )..addListener(_followCaretScroll);
  double _caretScrollTarget = 0;

  QuillController get controller => _controller;

  @visibleForTesting
  ChecklistDragController get checklistDrag => _drag;

  RenderEditor? get _renderEditor => _editorKey.currentState?.renderEditor;

  RenderBox? get _overlayBox =>
      _stackKey.currentContext?.findRenderObject() as RenderBox?;

  @override
  void initState() {
    super.initState();
    _controller = _createController(widget.initialContent);
    _controller.readOnly = !widget.canEdit;
    _selection = _controller.selection;
    _isBlank = _isBlankNote(_controller.document);
    _sorter = ChecklistSorter(
      _controller,
      isEnabled: () => widget.sortChecklistItems,
      delay: () => context.motion(AnchorTokens.motionDurationSinkDelay),
      compose: _composeMove,
    );
    _drag = ChecklistDragController(
      controller: _controller,
      editor: () => _renderEditor,
      overlay: () => _overlayBox,
      scrollController: () => widget.scrollController,
      vsync: this,
      onDrop: _composeWithoutFocus,
      visibleArea: () => widget.visibleArea?.call(),
      isFolded: (offset) => _lists.isFolded(offset),
      listEndGap: () => context.noteTypography.listEndGap,
    )..dragged.addListener(_dragChanged);
    _refreshLists();
    _listen();
    widget.focusNode.addListener(_onFocusChanged);
    _repaintMarks();
    unawaited(EditorTextMenu.prepare());
    _menuReopener = EditorMenuReopener(
      isScrolling: () => mounted
          ? context
                .findAncestorStateOfType<ScrollableState>()
                ?.position
                .isScrollingNotifier
          : null,
      selection: () => _controller.selection,
      open: () => _editorKey.currentState?.showToolbar(),
    );
  }

  /// `changes` belongs to the document: listen again after `document =`.
  void _listen() {
    _onChangedSub = _controller.changes.listen((change) {
      _followUndoable(change);
      _refreshLists();
      widget.onChanged?.call();
      _repaintMarks();
      _sorter.handleChange(change);
      _checkBlank();
    });
    _controller
      ..addListener(_checkSlash)
      ..addListener(_checkSelection);
  }

  void _unlisten() {
    _onChangedSub?.cancel();
    _controller
      ..removeListener(_checkSlash)
      ..removeListener(_checkSelection);
  }

  void _checkSelection() {
    final selection = _controller.selection;
    if (selection == _selection) return;
    _selection = selection;
    if (_overlapsFoldedLines(selection)) _unfoldSoon();
    widget.onSelectionChanged?.call(selection);
  }

  bool _overlapsFoldedLines(TextSelection selection) {
    if (!selection.isValid || _lists.folded.isEmpty) return false;
    var line = _controller.document.queryChild(selection.start).node;
    while (line is Line) {
      if (isFoldedLine(line)) return true;
      if (line.documentOffset + line.length > selection.end) return false;
      line = line.nextLine;
    }
    return false;
  }

  void _unfoldSoon() {
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase != SchedulerPhase.persistentCallbacks) return _setFolded(false);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _setFolded(false);
    });
  }

  /// Must run before Quill builds the lines, whose leadings read it.
  void _refreshLists() {
    _lists = ListLines.of(
      _controller.document,
      canFold: widget.sortChecklistItems,
      isFolded: _isFolded,
    );
  }

  void _toggleFold() {
    _consumeNextEditorTap();
    _setFolded(!_isFolded);
  }

  void _setFolded(bool isFolded) {
    if (_isFolded == isFolded) return;
    _isFolded = isFolded;
    _refreshLists();
    _repaintMarks();
    setState(() {});
    widget.onCheckedFoldChanged?.call(isFolded);
  }

  void _dragChanged() {
    final isDragged = _drag.dragged.value != null;
    if (isDragged) {
      _sorter.cancelAll();
      _ghost.show();
    } else {
      _ghost.hide();
    }
    _repaintMarks();
    setState(() {});
  }

  void _composeWithoutFocus(Delta move) => _editWithoutFocus(
    () => _controller.compose(move, _controller.selection, ChangeSource.local),
  );

  void _composeMove(Delta move, TextSelection selection) => _editWithoutFocus(
    () => _controller
      ..compose(move, _controller.selection, ChangeSource.local)
      ..updateSelection(selection, ChangeSource.local),
  );

  void _checkBlank() {
    final isBlank = _isBlankNote(_controller.document);
    if (isBlank == _isBlank) return;
    setState(() => _isBlank = isBlank);
    widget.onBlankChanged?.call(isBlank);
  }

  /// Paint runs after layout in the same frame: the marks read the new lines.
  void _repaintMarks() => _paintTick.value++;

  @override
  void didUpdateWidget(covariant RichTextEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChanged);
      widget.focusNode.addListener(_onFocusChanged);
    }
    if (oldWidget.canEdit != widget.canEdit) {
      _controller.readOnly = !widget.canEdit;
    }
    if (widget.isCheckedFolded != oldWidget.isCheckedFolded) {
      _isFolded = widget.isCheckedFolded;
      _refreshLists();
    } else if (widget.sortChecklistItems != oldWidget.sortChecklistItems) {
      _refreshLists();
    }
    if (widget.initialContent != oldWidget.initialContent ||
        widget.contentVersion != oldWidget.contentVersion) {
      // The new text notifies the toolbar, which can't rebuild mid-build.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncExternalContent();
      });
    }
  }

  /// Doesn't fire [RichTextEditor.onChanged] or touch focus.
  void _syncExternalContent() {
    final incoming = _parseDocument(widget.initialContent);
    if (incoming.toDelta() == _controller.document.toDelta()) return;
    final previousOffset = _controller.selection.extentOffset;
    _drag.cancel();
    _sorter.cancelAll();
    _undoable = null;
    _unlisten();
    _editWithoutFocus(() {
      _controller.document = incoming;
      _refreshLists();
      _controller.updateSelection(
        TextSelection.collapsed(
          offset: previousOffset.clamp(0, _controller.document.length - 1),
        ),
        ChangeSource.silent,
      );
      _listen();
    });
    _checkBlank();
  }

  /// Edits without moving focus or raising the keyboard. Quill reads both
  /// guards during the next build.
  void _editWithoutFocus(VoidCallback edit) {
    _controller
      ..ignoreFocusOnTextChange = true
      ..skipRequestKeyboard = true;
    edit();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _controller
        ..ignoreFocusOnTextChange = false
        ..skipRequestKeyboard = false;
    });
  }

  @override
  void dispose() {
    _menuReopener.dispose();
    _caretScroll.dispose();
    for (final timer in _justCheckedTimers.values) {
      timer.cancel();
    }
    _drag
      ..dragged.removeListener(_dragChanged)
      ..dispose();
    _sorter.dispose();
    _unlisten();
    _undoable?._closedAs = _controller.document.toDelta();
    widget.focusNode.removeListener(_onFocusChanged);
    _controller.dispose();
    _slashHint?.dispose();
    _paintTick.dispose();
    _slashQuery.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    final wasEditing = _isEditing;
    if (!widget.canEdit && widget.focusNode.hasFocus) {
      SystemChannels.textInput.invokeMethod('TextInput.hide');
      setState(() => _isEditing = false);
    } else {
      setState(() => _isEditing = widget.focusNode.hasFocus);
    }
    if (wasEditing != _isEditing && widget.canEdit) {
      widget.onEditingChanged?.call(_isEditing);
    }
    _checkSlash();
  }

  QuillController _createController(String? content) {
    // ignore: experimental_member_use
    final config = QuillControllerConfig(
      // ignore: experimental_member_use
      clipboardConfig: QuillClipboardConfig(
        // ignore: experimental_member_use
        onClipboardPaste: _pasteClipboardAddress,
      ),
    );
    return QuillController(
      document: _parseDocument(content)
        ..setCustomRules(const [PlainInsertRule()]),
      selection: const TextSelection.collapsed(offset: 0),
      config: config,
      onReplaceText: _noteTyping,
    );
  }

  /// Quill sends typing here one character at a time, a paste all at once,
  /// and a word the keyboard corrects as the part that changed.
  bool _noteTyping(int index, int length, Object? data) {
    if (data == '' && length == 1 && _isBackspaceAtLineStart(index)) {
      if (!_controller.handleBackspaceAtLineStart(index + 1)) return true;
      _controller.updateSelection(
        TextSelection.collapsed(offset: index + 1),
        ChangeSource.local,
      );
      return false;
    }
    if (_isApplying || data is! String || data.isEmpty) return true;
    if (length > 0 && index + length == _controller.document.length) {
      _replaceKeepingLastBreak(index, length, data);
      return false;
    }
    if (data.length > 1 && _pasteTyped(index, length, data)) return false;
    final isRewrite =
        data.length > 1 && length > 0 && _replaceChanged(index, length, data);
    if (data == '/') _typedSlashOffset = index;
    if (data == '`') {
      final caret = index + 1;
      scheduleMicrotask(() => _afterBacktick(caret));
    }
    if (_typedBreak.hasMatch(data)) {
      final caret = index + data.length;
      final isTyped = data.length == 1 || length > 0;
      scheduleMicrotask(() => _afterTyping(caret, isTyped: isTyped));
    }
    return !isRewrite;
  }

  /// Keeps the line break every note ends with, which Quill can't take out,
  /// when a keyboard replaces text up to the end.
  void _replaceKeepingLastBreak(int index, int length, String data) {
    final text = data.endsWith('\n')
        ? data.substring(0, data.length - 1)
        : data;
    _controller.replaceText(
      index,
      length - 1,
      text,
      TextSelection.collapsed(offset: index + text.length),
    );
  }

  /// The keyboard's text and caret when the change is the keyboard's own,
  /// null for one the app or Quill makes, such as a paste.
  TextEditingValue? _keyboardChange(int index, int length, String data) {
    final value = switch (_editorKey.currentState) {
      final TextInputClient client => client.currentTextEditingValue,
      _ => null,
    };
    if (value == null) return null;
    final after = _controller.document.toPlainText().replaceRange(
      index,
      index + length,
      data,
    );
    // Without the last line break when the keyboard replaced that too.
    return value.text == after || '${value.text}\n' == after ? value : null;
  }

  /// Replaces only the words that differ, so the others keep their
  /// formatting. False when nothing is kept.
  bool _replaceChanged(int index, int length, String data) {
    final keyboard = _keyboardChange(index, length, data);
    if (keyboard == null) return false;
    final old = _controller.document.getPlainText(index, length);
    final caret = keyboard.selection;
    if (old == data) {
      _controller.updateSelection(caret, ChangeSource.local);
      return true;
    }
    final changes = (Delta()..insert(old)).diff(Delta()..insert(data));
    if (!changes.toList().any((op) => op.isRetain)) return false;
    final edits = <({int at, int deleted, String inserted})>[];
    var at = 0;
    for (final op in changes.toList()) {
      if (op.isRetain) {
        at += op.length!;
        continue;
      }
      final deleted = op.isDelete ? op.length! : 0;
      final inserted = op.isInsert ? op.data! as String : '';
      final last = edits.lastOrNull;
      if (last != null && last.at + last.deleted == at) {
        edits.last = (
          at: last.at,
          deleted: last.deleted + deleted,
          inserted: last.inserted + inserted,
        );
      } else {
        edits.add((at: at, deleted: deleted, inserted: inserted));
      }
      at += deleted;
    }
    // From the end, so earlier offsets stay valid.
    for (final (order, edit) in edits.reversed.indexed) {
      final start = index + edit.at;
      _apply(
        () => _controller.replaceText(
          start,
          edit.deleted,
          edit.inserted,
          order == edits.length - 1
              ? caret
              : TextSelection.collapsed(offset: start + edit.inserted.length),
        ),
      );
    }
    return true;
  }

  /// The menu's Paste: an address goes in as a link.
  Future<bool> _pasteClipboardAddress() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final selection = _controller.selection;
    if (!mounted || !selection.isValid) return false;
    return _pasteAddress(
      selection.start,
      selection.end - selection.start,
      clip?.text ?? '',
    );
  }

  /// Apple's Paste and a keyboard's clipboard put text in as if typed. As
  /// with the menu's Paste, an address goes in as a link, and words copied
  /// from a note keep their formatting.
  bool _pasteTyped(int index, int length, String data) {
    final selection = _controller.selection;
    // Quill sends only what changed: over a selection, the start the pasted
    // text shares with it is left out.
    final isOverSelection =
        !selection.isCollapsed &&
        index >= selection.start &&
        index + length == selection.end;
    final start = isOverSelection ? selection.start : index;
    final end = index + length;
    final text = isOverSelection
        ? _controller.document.getPlainText(start, index - start) + data
        : data;
    final formatting = EditorTextMenu.copiedFormatting(text);
    if (formatting == null) return _pasteAddress(start, end - start, text);
    _apply(
      () => _controller.replaceText(
        start,
        end - start,
        formatting,
        TextSelection.collapsed(offset: start + text.length),
      ),
    );
    return true;
  }

  bool _pasteAddress(int start, int length, String text) {
    var isLinked = false;
    _apply(() => isLinked = _controller.pasteAddress(start, length, text));
    return isLinked;
  }

  bool _isBackspaceAtLineStart(int index) {
    final selection = _controller.selection;
    return !_isApplying &&
        widget.canEdit &&
        selection.end == index + 1 &&
        (selection.isCollapsed || selection.start == index) &&
        _controller.document.getPlainText(index, 1) == '\n';
  }

  /// Runs once Quill has moved the caret past what was typed.
  void _afterTyping(int caret, {required bool isTyped}) {
    if (!mounted) return;
    final selection = _controller.selection;
    if (!selection.isCollapsed || selection.baseOffset != caret) return;
    if (_ownUndoStep(_controller.applyMarkdownShortcut)) {
      Haptics.selection();
    } else if (isTyped) {
      _ownUndoStep(() => _controller.linkTypedAddress(caret - 1));
    }
  }

  void _afterBacktick(int caret) {
    if (!mounted) return;
    final selection = _controller.selection;
    if (!selection.isCollapsed || selection.baseOffset != caret) return;
    if (_ownUndoStep(_controller.applyInlineCodeShortcut)) Haptics.selection();
  }

  /// Quill merges edits made close together into one Undo step.
  bool _ownUndoStep(bool Function() edit) {
    final history = _controller.document.history;
    final lastRecorded = history.lastRecorded;
    history.lastRecorded = 0;
    final didEdit = edit();
    history.lastRecorded = didEdit ? 0 : lastRecorded;
    return didEdit;
  }

  void _apply(VoidCallback edit) {
    _isApplying = true;
    try {
      edit();
    } finally {
      _isApplying = false;
    }
  }

  Document _parseDocument(String? content) {
    final ops = decodeNoteOps(content);
    if (ops.isEmpty) return Document();
    try {
      return Document.fromJson(ops);
    } catch (_) {
      return Document();
    }
  }

  String getContent() =>
      jsonEncode({'ops': _controller.document.toDelta().toJson()});

  bool matchesContent(String? content) =>
      _parseDocument(content).toDelta() == _controller.document.toDelta();

  String getPlainText() => _controller.document.toPlainText().trim();

  bool get isEmpty => _controller.document.toPlainText().trim().isEmpty;

  bool get isBlank => _isBlank;

  bool get hasFocus => widget.focusNode.hasFocus;

  /// The text after a typed "/"; null when there is no slash to answer.
  ValueListenable<String?> get slashQuery => _slashQuery;

  TextSelection get selection => _controller.selection;

  bool get hasSelection => !_controller.selection.isCollapsed;

  String textIn(TextRange range) => range.isCollapsed
      ? ''
      : _controller.document.toPlainText().substring(range.start, range.end);

  /// Stops before checked items folded at the end.
  void focusEnd() {
    widget.focusNode.requestFocus();
    _controller.updateSelection(
      TextSelection.collapsed(
        offset: _nearestVisibleOffset(_controller.document.length - 1),
      ),
      ChangeSource.local,
    );
  }

  int _nearestVisibleOffset(int offset) {
    for (final range in _lists.folded.reversed) {
      if (range.start > 0 && offset >= range.start && offset <= range.end) {
        offset = range.start - 1;
      }
    }
    return offset;
  }

  /// In global coordinates; null until the caret's line is laid out.
  Rect? caretRect() {
    final editor = _renderEditor;
    if (editor == null || !editor.attached) return null;
    final caret = _controller.selection.extent;
    final line = editor.childAtPosition(caret).container;
    if (!line.containsOffset(caret.offset)) return null;
    final local = editor.getLocalRectForCaret(caret);
    return editor.localToGlobal(local.topLeft) & local.size;
  }

  double get scrollSpace {
    final scroll = widget.scrollController;
    if (!scroll.hasClients || !scroll.position.hasContentDimensions) return 0;
    return math.max(0, scroll.position.maxScrollExtent - scroll.offset);
  }

  /// Scrolls the caret's line above [y] on the screen. Runs frame by frame:
  /// Quill's own scroll to the caret cuts an animateTo short.
  void keepCaretAbove(double y) {
    final caret = caretRect();
    final scroll = widget.scrollController;
    if (caret == null || !scroll.hasClients) return;
    final position = scroll.position;
    final overlap = caret.bottom - y;
    if (overlap < 0.5) return;
    final target = math.min(
      position.pixels + overlap,
      position.maxScrollExtent,
    );
    final isRunning = _caretScroll.isAnimating;
    if (isRunning && (target - _caretScrollTarget).abs() < 0.5) return;
    final velocity = isRunning ? _caretScroll.velocity : 0.0;
    _caretScrollTarget = target;
    _caretScroll.value = position.pixels;
    _caretScroll.springTo(target, spring: Spring.keyboard, velocity: velocity);
  }

  void _followCaretScroll() {
    final scroll = widget.scrollController;
    if (!scroll.hasClients ||
        scroll.position.userScrollDirection != ScrollDirection.idle) {
      _caretScroll.stop();
      return;
    }
    scroll.position.jumpTo(_caretScroll.value);
  }

  /// Without focus, adds a new line of [kind] at the end.
  void applyLineKind(LineKind kind) {
    if (hasFocus) {
      _controller.setLineKind(kind);
    } else {
      widget.focusNode.requestFocus();
      _apply(() => _controller.appendLine(kind));
    }
  }

  void applyLineStyle(LineKind kind) => _controller.setLineKind(kind);

  void startLineAtTop(LineKind kind) {
    widget.focusNode.requestFocus();
    _controller.startLineAtTop(kind);
  }

  void addFirstLine(String text) {
    widget.focusNode.requestFocus();
    _ownUndoStep(() {
      _controller.addFirstLine(text);
      return true;
    });
  }

  void paintHighlight(String name) {
    if (hasSelection) _controller.setHighlight(name);
  }

  void clearHighlight() {
    if (hasSelection) _controller.setHighlight(null);
  }

  void setLink(TextRange range, String text, String url) => _apply(() {
    if (range.isCollapsed) {
      _controller.insertLink(range.start, text, url);
    } else {
      _controller.replaceWithLink(
        range.start,
        range.end - range.start,
        text,
        url,
      );
    }
  });

  void removeLink(EditorLink link) =>
      _controller.removeLinkAt(link.start, link.length);

  ({int items, int checked}) get checklistCount {
    final lines = parseDocumentLines(_controller.document);
    return (
      items: lines.where((line) => line.isChecklist).length,
      checked: lines.where((line) => line.isChecked).length,
    );
  }

  UndoableEdit? uncheckAll() => _editChecked(buildUncheckAllDelta);

  UndoableEdit? deleteChecked() => _editChecked(buildDeleteCheckedDelta);

  UndoableEdit? _editChecked(Delta? Function(List<ParsedLine> lines) build) {
    final lines = parseDocumentLines(_controller.document);
    final change = build(lines);
    if (change == null) return null;
    _sorter.cancelAll();
    final edit = UndoableEdit._(
      this,
      lines.where((line) => line.isChecked).length,
      change,
      _controller.document.toDelta(),
    );
    _ownUndoStep(() {
      _composeWithoutFocus(change);
      return true;
    });
    edit._steps = _controller.document.history.stack.undo.length;
    return _undoable = edit;
  }

  void _followUndoable(DocChange change) {
    final edit = _undoable;
    if (edit == null) return;
    if (!edit._hasSeenOwnChange) {
      edit._hasSeenOwnChange = change.change == edit._change;
    } else if (_controller.document.history.stack.undo.length < edit._steps) {
      _undoable = null;
    } else {
      edit._since = edit._since.compose(change.change);
    }
  }

  bool _undo(UndoableEdit edit) {
    if (!mounted || _undoable != edit) return false;
    _undoable = null;
    final history = _controller.document.history;
    final inverse = edit._inverse;
    if (edit._since.isNotEmpty || history.stack.undo.length != edit._steps) {
      _ownUndoStep(() {
        _composeWithoutFocus(inverse);
        return true;
      });
      return true;
    }
    history.ignoreChange = true;
    _composeWithoutFocus(inverse);
    history
      ..ignoreChange = false
      ..lastRecorded = 0;
    history.stack.undo.removeLast();
    history.stack.redo.add(edit._change);
    return true;
  }

  void clearSlash() {
    final slash = _slashQuery.value;
    if (slash == null) return;
    final end = _controller.selection.baseOffset;
    final start = end - slash.length - 1;
    if (start < 0) return;
    _controller.replaceText(
      start,
      slash.length + 1,
      '',
      TextSelection.collapsed(offset: start),
    );
    _slashQuery.value = null;
  }

  void _checkSlash() {
    final slashOffset = _typedSlashOffset;
    final query = slashOffset != null && widget.focusNode.hasFocus
        ? slashQueryAt(
            _controller,
            slashOffset: slashOffset,
            l10n: context.l10n,
          )
        : null;
    if (query == null) _typedSlashOffset = null;
    _slashQuery.value = query;
  }

  KeyEventResult? _onKeyPressed(KeyEvent event, Node? node) {
    final selection = _controller.selection;
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.backspace ||
        !widget.canEdit ||
        !selection.isCollapsed) {
      return null;
    }
    if (_controller.handleBackspaceAtLineStart(selection.baseOffset)) {
      return KeyEventResult.handled;
    }
    final onBackspaceAtStart = widget.onBackspaceAtStart;
    if (onBackspaceAtStart == null || selection.baseOffset != 0) return null;
    String? text;
    _editWithoutFocus(() => text = _controller.removeFirstLine());
    if (text == null) return null;
    onBackspaceAtStart(text!);
    return KeyEventResult.handled;
  }

  SlashHint _slashHintOf(TextStyle style) {
    final textScaler = MediaQuery.textScalerOf(context);
    final current = _slashHint;
    if (current != null &&
        current.focusNode == widget.focusNode &&
        current.style == style &&
        current.textScaler == textScaler &&
        current.hint == context.l10n.editorSlashHint) {
      return current;
    }
    if (current != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => current.dispose());
    }
    return _slashHint = SlashHint(
      controller: _controller,
      focusNode: widget.focusNode,
      editor: () => _renderEditor,
      stack: () => _overlayBox,
      style: style,
      textScaler: textScaler,
      hint: context.l10n.editorSlashHint,
    );
  }

  Widget? _buildLeading(Node node, LeadingConfig config) {
    if (node is! Line) return null;
    return buildListMarker(
      context,
      node,
      config,
      cache: _markers,
      role: _lists[node],
      palette: widget.palette,
      canEdit: widget.canEdit,
      drag: _drag,
      onToggle: _toggleCheckbox,
      wasJustChecked: _justCheckedTimers.containsKey,
      isFolded: _isFolded,
      onFold: _toggleFold,
      isDragged: _isDragged(node),
    );
  }

  bool _isDragged(Line line) {
    final dragged = _drag.dragged.value;
    if (dragged == null) return false;
    final offset = line.documentOffset;
    return offset >= dragged.start && offset <= dragged.end;
  }

  InlineSpan _buildSpan(
    BuildContext context,
    Node node,
    int nodeOffset,
    String text,
    TextStyle? style,
    GestureRecognizer? recognizer,
  ) {
    final line = node.parent;
    if (line is Line && isFoldedLine(line)) {
      return TextSpan(text: text, style: foldedTextStyle);
    }
    if (line is Line && _isDragged(line)) style = _draggedStyle(line, style);
    return defaultSpanBuilder(
      context,
      node,
      nodeOffset,
      text,
      style,
      recognizer,
    );
  }

  TextStyle _draggedStyle(Line line, TextStyle? style) {
    final isChecked =
        line.style.attributes[Attribute.list.key]?.value == 'checked';
    final ink = isChecked ? widget.palette.muted : context.anchor.appText;
    final color = style?.color ?? ink;
    return (style ?? const TextStyle()).copyWith(
      color: draggedColor(color),
      decorationColor: draggedColor(
        style?.decorationColor ??
            (isChecked ? ink.withValues(alpha: 0.55) : color),
      ),
    );
  }

  void _toggleCheckbox(Line line, bool checked) {
    Haptics.selection();
    if (checked) {
      _justCheckedTimers[line]?.cancel();
      _justCheckedTimers[line] = Timer(
        AnchorTokens.motionDurationTick,
        () => _justCheckedTimers.remove(line),
      );
    }
    _consumeNextEditorTap();
    _editWithoutFocus(
      () => _controller.formatText(
        line.documentOffset,
        0,
        checked ? Attribute.checked : Attribute.unchecked,
      ),
    );
  }

  /// Quill's own tap recognizer gets a tap on a control in the text too;
  /// _onEditorTapUp drops it.
  void _consumeNextEditorTap() {
    _consumeEditorTapUp = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _consumeEditorTapUp = false;
    });
  }

  bool _onEditorTapUp(
    TapUpDetails details,
    TextPosition Function(Offset offset) getPosition,
  ) {
    if (_consumeEditorTapUp) {
      _consumeEditorTapUp = false;
      return true;
    }
    final position = getPosition(details.globalPosition);
    // True ends the tap here: Quill won't move the caret or raise the keyboard.
    if (_showLinkAt(position.offset)) return !_isEditing;
    if (!widget.canEdit) widget.onReadOnlyTap?.call();
    return false;
  }

  /// A long press selects words, except on iOS in a note being edited, where
  /// it moves the caret.
  bool _isLongPressOnWords = false;

  bool _onLongPressStart(
    LongPressStartDetails details,
    TextPosition Function(Offset offset) getPosition,
  ) {
    final isEditing = widget.canEdit && widget.focusNode.hasFocus;
    if (widget.canEdit && !widget.focusNode.hasFocus) {
      widget.focusNode.requestFocus();
    }
    _isLongPressOnWords = !context.isCupertino || !isEditing;
    final editor = _renderEditor;
    // Quill selects the word itself everywhere but on iOS.
    if (editor == null || !context.isCupertino || !_isLongPressOnWords) {
      return false;
    }
    editor.onSelectionChanged(
      editor.selectWordAtPosition(getPosition(details.globalPosition)),
      SelectionChangedCause.longPress,
    );
    return true;
  }

  bool _onLongPressMove(
    LongPressMoveUpdateDetails details,
    TextPosition Function(Offset offset) getPosition,
  ) {
    final editor = _renderEditor;
    if (editor == null || !_isLongPressOnWords) return false;
    final pressed = editor.selectWordAtPosition(
      getPosition(details.globalPosition - details.offsetFromOrigin),
    );
    final underFinger = editor.selectWordAtPosition(
      getPosition(details.globalPosition),
    );
    final selection = underFinger.start < pressed.start
        ? TextSelection(
            baseOffset: pressed.end,
            extentOffset: underFinger.start,
          )
        : TextSelection(
            baseOffset: pressed.start,
            extentOffset: underFinger.end,
          );
    if (selection != _controller.selection) {
      editor.onSelectionChanged(selection, SelectionChangedCause.longPress);
    }
    return true;
  }

  /// Where the note shows, for the text menu.
  Rect _visibleArea() {
    final area = widget.visibleArea?.call();
    if (area != null) return area;
    final scroll = widget.scrollController;
    final box = scroll.hasClients
        ? scroll.position.context.notificationContext?.findRenderObject()
        : null;
    if (box is! RenderBox || !box.hasSize) return Rect.largest;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  void tapBeside(Offset globalPosition) {
    final editor = _renderEditor;
    if (editor == null || !editor.attached || !editor.hasSize) return;
    if (!widget.canEdit) return widget.onReadOnlyTap?.call();
    final local = editor.globalToLocal(globalPosition);
    if (local.dy >= editor.size.height) return focusEnd();
    final besideLine = Offset(
      local.dx < 0 ? 0 : editor.size.width - 1,
      math.max(0, local.dy),
    );
    final position = editor.getPositionForOffset(
      editor.localToGlobal(besideLine),
    );
    final offset = _nearestVisibleOffset(position.offset);
    _editorKey.currentState?.hideToolbar();
    _controller.updateSelection(
      offset == position.offset
          ? TextSelection.fromPosition(position)
          : TextSelection.collapsed(offset: offset),
      ChangeSource.local,
    );
    _editorKey.currentState?.requestKeyboard();
  }

  /// With this recognizer, Quill neither shows its link menu nor opens links.
  GestureRecognizer? _buildLinkRecognizer(Attribute attribute, Leaf leaf) {
    if (attribute.key != Attribute.link.key || attribute.value == null) {
      return null;
    }
    return LongPressGestureRecognizer()
      ..onLongPress = () => _showLinkAt(leaf.documentOffset);
  }

  bool _showLinkAt(int offset) {
    final editor = _renderEditor;
    final onLinkTap = widget.onLinkTap;
    if (editor == null || onLinkTap == null) return false;
    final link = _controller.linkAt(offset, editor);
    if (link == null) return false;
    Haptics.selection();
    onLinkTap(link);
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.palette;
    final spacing = NoteBlockSpacing(context.noteTypography);
    final styles = noteEditorStyles(
      context,
      muted: palette.muted,
      surface: palette.surface,
      border: palette.border,
      spacing: spacing,
    );
    final editor = Stack(
      key: _stackKey,
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: HighlightUnderlay(
                  repaint: _paintTick,
                  controller: _controller,
                  editor: () => _renderEditor,
                  stack: () => _overlayBox,
                  colors: palette.highlightFill,
                  isDragged: _isDragged,
                  typography: context.noteTypography,
                  textScaler: MediaQuery.textScalerOf(context),
                ),
              ),
            ),
          ),
        ),
        if (widget.hasSlashHint && widget.canEdit)
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _slashHintOf(
                    styles.paragraph!.style.copyWith(color: palette.muted),
                  ),
                ),
              ),
            ),
          ),
        CollapsedBlockSpacing(
          spacing: spacing,
          editor: () => _renderEditor,
          changes: _controller,
          child: QuillEditor.basic(
            controller: _controller,
            focusNode: widget.focusNode,
            scrollController: widget.scrollController,
            config: QuillEditorConfig(
              placeholder: widget.canEdit && !_isEditing && _isBlank
                  ? context.l10n.editorPlaceholder
                  : null,
              padding: EdgeInsets.zero,
              autoFocus: false,
              expands: false,
              scrollable: false,
              scrollBottomInset: math.max(0, widget.bottomInset - _caretMargin),
              showCursor: widget.canEdit,
              enableInteractiveSelection: true,
              customStyles: styles,
              customStyleBuilder: (attribute) =>
                  checkedLineStyle(attribute, palette.muted),
              textSpanBuilder: _buildSpan,
              // ignore: experimental_member_use
              customLeadingBlockBuilder: _buildLeading,
              // ignore: experimental_member_use
              onKeyPressed: _onKeyPressed,
              editorKey: _editorKey,
              onTapUp: _onEditorTapUp,
              onSingleLongTapStart: _onLongPressStart,
              onSingleLongTapMoveUpdate: _onLongPressMove,
              customRecognizerBuilder: _buildLinkRecognizer,
              contextMenuBuilder: (context, editor) => EditorTextMenu(
                editor: editor,
                visibleArea: _visibleArea,
                onClosedByIos: _menuReopener.closedByIos,
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(child: ChecklistDragOverlay(drag: _drag)),
        ),
      ],
    );
    return OverlayPortal(
      controller: _ghost,
      overlayChildBuilder: (context) => ChecklistDragGhost(drag: _drag),
      child: editor,
    );
  }
}

/// An edit made from outside the text, for a snackbar's Undo.
class UndoableEdit {
  UndoableEdit._(this._editor, this.count, this._change, this._before);

  final RichTextEditorState _editor;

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
  bool undo() => _editor._undo(this);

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

final _typedBreak = RegExp(r'^\S*[ \u00a0\n]$');

bool _isBlankNote(Document document) {
  for (final node in document.root.children) {
    if (node is! Line || lineKindOfLine(node) != LineKind.text) return false;
    for (final leaf in node.children) {
      if (leaf is! QuillText || leaf.value.trim().isNotEmpty) return false;
    }
  }
  return true;
}
