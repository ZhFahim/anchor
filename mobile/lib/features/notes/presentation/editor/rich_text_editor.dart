import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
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
import 'caret_handle_controller.dart';
import 'caret_scroller.dart';
import 'checklist_drag_controller.dart';
import 'checklist_drag_overlay.dart';
import 'checklist_fold.dart';
import 'checklist_lines.dart';
import 'checklist_sorter.dart';
import 'document_lines.dart';
import 'editor_format.dart';
import 'editor_geometry.dart';
import 'editor_handles.dart';
import 'editor_link.dart';
import 'editor_long_press.dart';
import 'editor_palette.dart';
import 'editor_styles.dart';
import 'editor_text_menu.dart';
import 'editor_typing.dart';
import 'highlight_underlay.dart';
import 'line_kind.dart';
import 'list_markers.dart';
import 'markdown_shortcuts.dart';
import 'note_text_controller.dart';
import 'plain_insert_rule.dart';
import 'selection_handles_controller.dart';
import 'slash_hint.dart';
import 'text_handle.dart';
import 'undoable_edit.dart';
import 'unknown_embed_builder.dart';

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
  late NoteTextController _controller;
  late final ChecklistSorter _sorter;
  late final ChecklistDragController _drag;
  late final CaretHandleController _caretHandle;
  late final SelectionHandlesController _selectionHandles;
  late final EditorLongPress _longPress;
  late final EditorTyping _typing;
  late final UndoableEdits _undoableEdits;
  late final CaretScroller _caretScroller;
  StreamSubscription<DocChange>? _onChangedSub;
  GlobalKey<EditorState> _editorKey = GlobalKey<EditorState>();
  late final EditorMenuReopener _menuReopener;
  final GlobalKey _stackKey = GlobalKey();
  final ValueNotifier<int> _paintTick = ValueNotifier(0);
  final ValueNotifier<String?> _slashQuery = ValueNotifier(null);

  late final Listenable _handleMoves = Listenable.merge([
    _controller,
    _paintTick,
    _caretHandle,
    _selectionHandles,
  ]);
  bool _isHandleRefreshScheduled = false;

  late final EditorGeometry _geometry = EditorGeometry(
    editor: () => _renderEditor,
    visibleArea: _visibleArea,
    screenHeight: () {
      final view = View.of(context);
      return view.physicalSize.height / view.devicePixelRatio;
    },
    scrollController: () => widget.scrollController,
    visibleOffset: (offset) {
      final nearest = _nearestVisibleOffset(offset);
      return _lists.isFolded(nearest) ? null : nearest;
    },
  );

  int? _typedSlashOffset;
  late TextSelection _selection;
  bool _isEditing = false;
  late bool _isBlank;
  SlashHint? _slashHint;

  final Map<Line, Timer> _justCheckedTimers = {};
  final OverlayPortalController _ghost = OverlayPortalController();
  final _hiddenControls = HiddenSelectionControls();
  final ListMarkerCache _markers = ListMarkerCache();
  ListLines _lists = ListLines.empty;
  late bool _isFolded = widget.isCheckedFolded;
  bool _isEditingWithoutFocus = false;
  bool _isMovingItem = false;

  /// Quill keeps this much under the caret on its own.
  static const double _caretMargin = AnchorTokens.space8;

  NoteTextController get controller => _controller;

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
      onDrop: _composeMove,
      visibleArea: _visibleArea,
      isFolded: () => _lists.folded.isNotEmpty,
      listEndGap: () => context.noteTypography.listEndGap,
    )..dragged.addListener(_dragChanged);
    _caretHandle = CaretHandleController(
      controller: _controller,
      geometry: _geometry,
      vsync: this,
      onDragStart: _hideTextMenu,
      onTap: _toggleTextMenu,
    );
    _selectionHandles = SelectionHandlesController(
      controller: _controller,
      geometry: _geometry,
      vsync: this,
      onDragStart: _hideTextMenu,
      onDragEnd: () => _editorKey.currentState?.showToolbar(),
      onTap: _toggleTextMenu,
    );
    _longPress = EditorLongPress(
      controller: _controller,
      editor: () => _renderEditor,
      caret: _caretHandle,
    );
    _typing = EditorTyping(
      controller: _controller,
      keyboardValue: () => switch (_editorKey.currentState) {
        final TextInputClient client => client.currentTextEditingValue,
        _ => null,
      },
      isChecklistSorted: () => widget.sortChecklistItems,
      onSlash: (offset) => _typedSlashOffset = offset,
    );
    _undoableEdits = UndoableEdits(
      controller: _controller,
      compose: _composeWithoutFocus,
    );
    _caretScroller = CaretScroller(
      scrollController: () => widget.scrollController,
      vsync: this,
    );
    _refreshLists();
    _listen();
    widget.focusNode.addListener(_onFocusChanged);
    widget.scrollController.addListener(_refreshHandles);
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
      _undoableEdits.follow(change);
      _refreshLists();
      _unfoldAtCaret(change);
      _caretHandle.hide();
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
    if (_isMovingItem) return;
    final selection = _controller.selection;
    final previous = _selection;
    if (selection == previous) return;
    _caretHandle.selectionChanged(previous, selection);
    _selection = selection;
    _selectionHandles.update(hasFocus: hasFocus);
    if (hasFocus &&
        !_isCharacterBefore(previous, selection) &&
        _overlapsFoldedLines(selection)) {
      // Undo moves the caret before its change arrives here.
      _refreshLists();
      if (_overlapsFoldedLines(selection)) _unfoldSoon();
    }
    widget.onSelectionChanged?.call(selection);
  }

  /// For Backspace, an iPhone's keyboard first selects what it takes out.
  bool _isCharacterBefore(TextSelection caret, TextSelection selection) =>
      caret.isCollapsed &&
      selection.start == caret.start - 1 &&
      selection.end == caret.start;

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

  void _unfoldAtCaret(DocChange change) {
    if (_isEditingWithoutFocus || change.source != ChangeSource.local) return;
    final changesText = change.change.toList().any((op) => !op.isRetain);
    if (changesText && _overlapsFoldedLines(_controller.selection)) {
      _unfoldSoon();
    }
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
    _hideTextMenu();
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

  void _composeMove(Delta move, TextSelection? selection) {
    if (move.isEmpty &&
        !_overlapsFoldedLines(selection ?? _controller.selection)) {
      return;
    }
    _editWithoutFocus(() {
      final toggledStyle = _controller.toggledStyle;
      final caretBefore = _controller.selection.baseOffset;
      _isMovingItem = true;
      _controller.compose(move, _controller.selection, ChangeSource.local);
      _isMovingItem = false;
      _refreshLists();
      _controller
        ..updateSelection(
          _outsideFold(selection ?? _controller.selection),
          ChangeSource.local,
        )
        ..keepStepCarets(undone: caretBefore)
        ..forceToggledStyle(toggledStyle);
    });
  }

  TextSelection _outsideFold(TextSelection selection) => selection.isCollapsed
      ? TextSelection.collapsed(
          offset: _nearestVisibleOffset(selection.baseOffset),
        )
      : selection;

  void _checkBlank() {
    final isBlank = _isBlankNote(_controller.document);
    if (isBlank == _isBlank) return;
    setState(() => _isBlank = isBlank);
    widget.onBlankChanged?.call(isBlank);
  }

  /// Paint runs after layout in the same frame: the marks read the new lines.
  void _repaintMarks() {
    _paintTick.value++;
    _refreshHandles();
  }

  void _refreshHandles() {
    if (_isHandleRefreshScheduled) return;
    _isHandleRefreshScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isHandleRefreshScheduled = false;
      if (!mounted) return;
      _caretHandle.refresh();
      _selectionHandles.refresh();
    });
  }

  @override
  void didUpdateWidget(covariant RichTextEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      oldWidget.focusNode.removeListener(_onFocusChanged);
      widget.focusNode.addListener(_onFocusChanged);
    }
    if (oldWidget.scrollController != widget.scrollController) {
      oldWidget.scrollController.removeListener(_refreshHandles);
      widget.scrollController.addListener(_refreshHandles);
    }
    _refreshHandles();
    if (oldWidget.canEdit != widget.canEdit) {
      _controller.readOnly = !widget.canEdit;
      // Quill follows the focus only when it starts out editable.
      _editorKey = GlobalKey<EditorState>();
      if (!widget.canEdit) _caretHandle.hide();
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
    final before = _controller.document.toDelta();
    final after = incoming.toDelta();
    if (after == before) return;
    final offset = before
        .diff(after)
        .transformPosition(_controller.selection.extentOffset, force: false);
    _drag.cancel();
    _caretHandle.hide();
    _sorter.cancelAll();
    _undoableEdits.forget();
    _unlisten();
    _editWithoutFocus(() {
      _controller.document = incoming;
      _refreshLists();
      _controller.updateSelection(
        TextSelection.collapsed(
          offset: offset.clamp(0, _controller.document.length - 1),
        ),
        ChangeSource.silent,
      );
      _listen();
    });
    _checkSelection();
    _hideTextMenu();
    _checkBlank();
  }

  /// Call right after an edit to keep the focus and the keyboard as they are.
  void leaveFocus() => _editWithoutFocus(() {});

  /// Edits without moving focus or raising the keyboard. Quill reads both
  /// guards during the next build.
  void _editWithoutFocus(VoidCallback edit) {
    _isEditingWithoutFocus = true;
    _controller
      ..ignoreFocusOnTextChange = true
      ..skipRequestKeyboard = true;
    edit();
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _isEditingWithoutFocus = false;
      _controller
        ..ignoreFocusOnTextChange = false
        ..skipRequestKeyboard = false;
    });
  }

  @override
  void dispose() {
    _menuReopener.dispose();
    _caretScroller.dispose();
    _typing.dispose();
    for (final timer in _justCheckedTimers.values) {
      timer.cancel();
    }
    _drag
      ..dragged.removeListener(_dragChanged)
      ..dispose();
    widget.scrollController.removeListener(_refreshHandles);
    _caretHandle.dispose();
    _selectionHandles.dispose();
    _sorter.dispose();
    _unlisten();
    _undoableEdits.close();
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
    if (!hasFocus) _caretHandle.hide();
    _selectionHandles.update(hasFocus: hasFocus);
    _checkSlash();
  }

  NoteTextController _createController(String? content) {
    // ignore: experimental_member_use
    final config = QuillControllerConfig(
      // ignore: experimental_member_use
      clipboardConfig: QuillClipboardConfig(
        // ignore: experimental_member_use
        onClipboardPaste: () async {
          await _typing.pasteClipboard();
          return true;
        },
        // ignore: experimental_member_use
        enableExternalRichPaste: false,
      ),
    );
    return NoteTextController(
      document: _parseDocument(content)
        ..setCustomRules(const [PlainInsertRule()]),
      selection: const TextSelection.collapsed(offset: 0),
      config: config,
      onReplaceText: (index, length, data) =>
          _typing.replaceText(index, length, data),
      isFloatingCursorActive: () => _geometry.isFloatingCursorActive,
    );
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

  TextRange get selectedWords {
    final text = textIn(selection);
    final start = selection.start + text.length - text.trimLeft().length;
    return TextRange(start: start, end: start + text.trim().length);
  }

  EditorLink? get selectedLink {
    final editor = _renderEditor;
    final words = selectedWords;
    if (editor == null || words.isCollapsed) return null;
    return _controller.linkAt(words.start, editor);
  }

  String textIn(TextRange range) => range.isCollapsed
      ? ''
      : _controller.document.toPlainText().substring(range.start, range.end);

  void focusStart() {
    widget.focusNode.requestFocus();
    _controller.updateSelection(
      const TextSelection.collapsed(offset: 0),
      ChangeSource.local,
    );
    _showCaret();
  }

  /// Stops before checked items folded at the end.
  void focusEnd() {
    widget.focusNode.requestFocus();
    _controller.updateSelection(
      TextSelection.collapsed(
        offset: _nearestVisibleOffset(_controller.document.length - 1),
      ),
      ChangeSource.local,
    );
    _showCaret();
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
  Rect? caretRect() => _geometry.caretAt(_controller.selection.extent);

  double get scrollSpace {
    final scroll = widget.scrollController;
    if (!scroll.hasClients || !scroll.position.hasContentDimensions) return 0;
    return math.max(0, scroll.position.maxScrollExtent - scroll.offset);
  }

  /// Scrolls the caret's line above [y] on the screen.
  void keepCaretAbove(double y) {
    final caret = caretRect();
    if (caret != null) _caretScroller.keepAbove(caret, y);
  }

  /// Without focus, adds a new line of [kind] at the end.
  void applyLineKind(LineKind kind) {
    if (hasFocus) {
      _controller.setLineKind(kind);
    } else {
      widget.focusNode.requestFocus();
      _typing.apply(() => _controller.appendLine(kind));
    }
  }

  void applyLineStyle(LineKind kind) => _controller.setLineKind(kind);

  void startLineAtTop(LineKind kind) {
    widget.focusNode.requestFocus();
    _controller.startLineAtTop(kind);
  }

  void addFirstLine(String text) {
    widget.focusNode.requestFocus();
    _controller.ownUndoStep(() {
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

  void setLink(TextRange range, String text, String url) => _typing.apply(() {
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
    return _undoableEdits.make(
      change,
      count: lines.where((line) => line.isChecked).length,
    );
  }

  void clearSlash({bool withSpace = false}) {
    final slash = _slashQuery.value;
    if (slash == null) return;
    final end = _controller.selection.baseOffset;
    var start = end - slash.length - 1;
    if (start < 0) return;
    if (withSpace && _isSpareSpace(start - 1, end)) start--;
    _controller.replaceText(
      start,
      end - start,
      '',
      TextSelection.collapsed(offset: start),
    );
    _slashQuery.value = null;
  }

  void closeSlash() {
    _typedSlashOffset = null;
    _checkSlash();
  }

  bool _isSpareSpace(int index, int end) {
    final document = _controller.document;
    return index > 0 &&
        document.queryChild(index).offset > 0 &&
        document.getPlainText(index, 1) == ' ' &&
        const {' ', '\n'}.contains(document.getPlainText(end, 1));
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
    _editWithoutFocus(
      () => _controller.ownUndoStep(
        () => (text = _controller.removeFirstLine()) != null,
      ),
    );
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
    if (line is Line && isMediumLink(node, line)) {
      style = style?.copyWith(fontWeight: FontWeight.w500);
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
    _editWithoutFocus(
      () => _controller.formatText(
        line.documentOffset,
        0,
        checked ? Attribute.checked : Attribute.unchecked,
      ),
    );
  }

  bool _onEditorTapUp(
    TapUpDetails details,
    TextPosition Function(Offset offset) getPosition,
  ) {
    final position = getPosition(details.globalPosition);
    // True ends the tap here: Quill won't move the caret or raise the keyboard.
    if (_showLinkAt(position.offset)) {
      _caretHandle.hide();
      return !_isEditing;
    }
    if (widget.canEdit) {
      // Quill moves the caret to the tap once this returns.
      scheduleMicrotask(_showCaret);
    } else {
      widget.onReadOnlyTap?.call();
    }
    return false;
  }

  /// Call after a tap in the text. Unfolds the item the caret is in.
  void _showCaret() {
    if (!mounted || !widget.canEdit) return;
    if (_overlapsFoldedLines(_controller.selection)) _unfoldSoon();
    if (!context.isCupertino) _caretHandle.show();
  }

  void _toggleTextMenu() {
    final editor = _editorKey.currentState;
    if (editor == null || editor.showToolbar()) return;
    _hideTextMenu();
  }

  void _hideTextMenu() => _editorKey.currentState?.hideToolbar(false);

  bool _onLongPressStart(
    LongPressStartDetails details,
    TextPosition Function(Offset offset) getPosition,
  ) {
    final isEditing = widget.canEdit && hasFocus;
    // Quill opens the text menu only with the focus.
    if (!hasFocus) widget.focusNode.requestFocus();
    return _longPress.start(details, getPosition, isEditing: isEditing);
  }

  /// Where the note shows, in global coordinates.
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
    if (local.dx < 0 && _toggleCheckboxBeside(position.offset, local.dy)) {
      return;
    }
    final offset = _nearestVisibleOffset(position.offset);
    _editorKey.currentState?.hideToolbar();
    _controller.updateSelection(
      offset == position.offset
          ? TextSelection.fromPosition(position)
          : TextSelection.collapsed(offset: offset),
      ChangeSource.local,
    );
    _editorKey.currentState?.requestKeyboard();
    _showCaret();
  }

  /// False when there is no checkbox at [y] in the editor.
  bool _toggleCheckboxBeside(int offset, double y) {
    final line = _controller.document.queryChild(offset).node;
    if (line is! Line || isFoldedLine(line)) return false;
    final attributes = line.style.attributes;
    final kind = attributes[Attribute.list.key]?.value;
    final isChecked = kind == Attribute.checked.value;
    if (attributes.containsKey(Attribute.indent.key) ||
        !isChecked && kind != Attribute.unchecked.value) {
      return false;
    }
    final firstRow = _renderEditor!.getLocalRectForCaret(
      TextPosition(offset: line.documentOffset),
    );
    if ((y - firstRow.center.dy).abs() > firstRow.height) return false;
    _toggleCheckbox(line, !isChecked);
    return true;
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
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.canEdit ? focusEnd : widget.onReadOnlyTap,
          ),
        ),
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
            key: ObjectKey(_editorKey),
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
              unknownEmbedBuilder: UnknownEmbedBuilder(palette: palette),
              // ignore: experimental_member_use
              customLeadingBlockBuilder: _buildLeading,
              // ignore: experimental_member_use
              onKeyPressed: _onKeyPressed,
              editorKey: _editorKey,
              onTapUp: _onEditorTapUp,
              onSingleLongTapStart: _onLongPressStart,
              onSingleLongTapMoveUpdate: _longPress.move,
              onSingleLongTapEnd: _longPress.end,
              customRecognizerBuilder: _buildLinkRecognizer,
              textSelectionControls: _hiddenControls,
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
        _buildHandleAnchor(_caretHandle.link, () => _caretHandle.tip),
        for (final edge in SelectionEdge.values)
          _buildHandleAnchor(
            _selectionHandles.linkOf(edge),
            () => _selectionHandles.tipOf(edge),
          ),
      ],
    );
    return EditorHandles(
      caret: _caretHandle,
      selection: _selectionHandles,
      child: OverlayPortal(
        controller: _ghost,
        overlayChildBuilder: (context) => ChecklistDragGhost(drag: _drag),
        child: Listener(
          // Quill reports no end for a long press that iOS takes away.
          onPointerCancel: (_) => _caretHandle.endDrag(),
          child: editor,
        ),
      ),
    );
  }

  Widget _buildHandleAnchor(LayerLink link, Offset? Function() tip) =>
      Positioned.fill(
        child: IgnorePointer(
          child: TextHandleAnchor(link: link, tip: tip, repaint: _handleMoves),
        ),
      );
}

bool _isBlankNote(Document document) {
  for (final node in document.root.children) {
    if (node is! Line || lineKindOfLine(node) != LineKind.text) return false;
    for (final leaf in node.children) {
      if (leaf is! QuillText || leaf.value.trim().isNotEmpty) return false;
    }
  }
  return true;
}
