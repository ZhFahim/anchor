import 'package:dart_quill_delta/dart_quill_delta.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/text_menu/android_text_menu.dart';
import '../../../../core/text_menu/ios_text_menu.dart';

/// The note editor's text menu: Android's floating menu or Apple's edit menu
/// with what they offer in a text field, or Flutter's drawing of it.
class EditorTextMenu extends StatefulWidget {
  const EditorTextMenu({
    super.key,
    required this.editor,
    required this.visibleArea,
    this.onClosedByIos,
  });

  final QuillRawEditorState editor;

  /// In global coordinates. No menu while the selection is outside it.
  final Rect Function() visibleArea;

  /// Called when iOS closes Apple's menu itself, such as at a touch elsewhere.
  final VoidCallback? onClosedByIos;

  static List<ProcessTextAction> _processTextActions = const [];
  static bool _isLiveTextAvailable = false;

  /// The words Apple's Copy or Cut last put on the clipboard, with the
  /// formatting it leaves out.
  static ({String text, Delta formatting})? _copied;

  /// Loads what the phone adds to the menu: other apps' text actions on
  /// Android, Scan Text on iOS.
  static Future<void> prepare() async {
    if (AndroidTextMenu.isSupported) {
      _processTextActions = await DefaultProcessTextService()
          .queryTextActions();
    } else if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      try {
        _isLiveTextAvailable = await LiveText.isLiveTextInputAvailable();
      } on MissingPluginException {
        _isLiveTextAvailable = false;
      } on PlatformException {
        _isLiveTextAvailable = false;
      }
    }
  }

  /// The formatting of [text] when Apple's Paste puts in words copied from a
  /// note, null otherwise.
  static Delta? copiedFormatting(String text) {
    final copied = _copied;
    if (copied == null || copied.text != text || !IOSTextMenu.holdsLastCopy) {
      return null;
    }
    return copied.formatting;
  }

  @visibleForTesting
  static void resetForTesting() {
    _processTextActions = const [];
    _isLiveTextAvailable = false;
    _copied = null;
  }

  @visibleForTesting
  static set processTextActionsForTesting(List<ProcessTextAction> actions) =>
      _processTextActions = actions;

  @visibleForTesting
  static set isLiveTextAvailableForTesting(bool isAvailable) =>
      _isLiveTextAvailable = isAvailable;

  @override
  State<EditorTextMenu> createState() => _EditorTextMenuState();
}

class _EditorTextMenuState extends State<EditorTextMenu> {
  static final _objectReplacement = String.fromCharCode(
    Embed.kObjectReplacementInt,
  );

  final _processText = DefaultProcessTextService();
  ValueListenable<bool>? _isScrolling;

  QuillRawEditorState get _editor => widget.editor;

  @override
  void initState() {
    super.initState();
    _listenToScrolling();
  }

  @override
  void didUpdateWidget(covariant EditorTextMenu oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.editor != widget.editor) _listenToScrolling();
  }

  @override
  void dispose() {
    _isScrolling?.removeListener(_onScrolling);
    super.dispose();
  }

  /// The menu hides while the note scrolls and comes back where the selection
  /// ends up.
  void _listenToScrolling() {
    _isScrolling?.removeListener(_onScrolling);
    _isScrolling = _editor.context
        .findAncestorStateOfType<ScrollableState>()
        ?.position
        .isScrollingNotifier;
    _isScrolling?.addListener(_onScrolling);
  }

  void _onScrolling() {
    if (mounted) setState(() {});
  }

  Rect _anchorOf(TextSelection selection) {
    final renderEditor = _editor.renderEditor;
    return TextSelectionToolbarAnchors.getSelectionRect(
      renderEditor,
      renderEditor.preferredLineHeight(TextPosition(offset: selection.start)),
      renderEditor.preferredLineHeight(TextPosition(offset: selection.end)),
      renderEditor.getEndpointsForSelection(selection),
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = _editor.textEditingValue;
    final selection = value.selection;
    if (!selection.isValid) return const SizedBox.shrink();
    final selected = selection.textInside(value.text);
    final hasText =
        !selection.isCollapsed &&
        selected.replaceAll(_objectReplacement, '').trim().isNotEmpty;
    final anchor = _anchorOf(selection);
    final isHidden =
        (_isScrolling?.value ?? false) ||
        !widget.visibleArea().overlaps(anchor);

    if (SystemContextMenu.isSupported(context) && _editor.hasConnection) {
      // Read now, as Cut has removed the words by the time the menu closes.
      final shown = isHidden || !hasText
          ? null
          : (
              text: selected,
              formatting: _editor.controller.document.toDelta().slice(
                selection.start,
                selection.end,
              ),
            );
      return IOSTextMenu(
        anchor: anchor,
        items: isHidden ? const [] : _appleItems(value, hasText: hasText),
        onSystemHide: () {
          widget.onClosedByIos?.call();
          _editor.hideToolbar(false);
        },
        onCopied: shown == null ? null : () => EditorTextMenu._copied = shown,
      );
    }
    if (isHidden) return const SizedBox.shrink();
    final items = _buttonItems(selection, selected, hasText: hasText);
    if (AndroidTextMenu.isSupported) {
      return AndroidTextMenu(
        anchor: anchor,
        buttonItems: items,
        field: AndroidTextMenuField(
          identity: _editor,
          readValue: () => _editor.textEditingValue,
          onSmartSelection: (selection) =>
              _editor.controller.updateSelection(selection, ChangeSource.local),
        ),
        onSystemHide: _onAndroidHide,
      );
    }
    return TextFieldTapRegion(
      child: AdaptiveTextSelectionToolbar.buttonItems(
        buttonItems: items,
        anchors: _editor.contextMenuAnchors,
      ),
    );
  }

  List<IOSSystemContextMenuItem> _appleItems(
    TextEditingValue value, {
    required bool hasText,
  }) {
    final selection = value.selection;
    return [
      if (!selection.isCollapsed) const IOSSystemContextMenuItemCut(),
      if (!selection.isCollapsed) const IOSSystemContextMenuItemCopy(),
      const IOSSystemContextMenuItemPaste(),
      // The text always ends in a line break.
      if (selection.isCollapsed && value.text.length > 1)
        const IOSSystemContextMenuItemSelectAll(),
      if (hasText) const IOSSystemContextMenuItemLookUp(),
      if (hasText) const IOSSystemContextMenuItemSearchWeb(),
      if (hasText) const IOSSystemContextMenuItemShare(),
      if (selection.isCollapsed && EditorTextMenu._isLiveTextAvailable)
        const IOSSystemContextMenuItemLiveText(),
    ];
  }

  /// Quill's own items without Cut and Copy at a bare caret, then what a
  /// text field on this platform adds.
  List<ContextMenuButtonItem> _buttonItems(
    TextSelection selection,
    String selected, {
    required bool hasText,
  }) {
    final isApple = defaultTargetPlatform == TargetPlatform.iOS;
    return [
      for (final item in _editor.contextMenuButtonItems)
        if (_keeps(item, selection, isApple: isApple)) item,
      if (hasText && isApple)
        ContextMenuButtonItem(
          kind: ContextMenuButtonKind.lookUp,
          onPressed: () {
            _editor.hideToolbar(false);
            _editor.lookUpSelection(SelectionChangedCause.toolbar);
          },
        ),
      if (hasText && isApple)
        ContextMenuButtonItem(
          kind: ContextMenuButtonKind.searchWeb,
          onPressed: () {
            _editor.hideToolbar(false);
            _editor.searchWebForSelection(SelectionChangedCause.toolbar);
          },
        ),
      if (hasText)
        ContextMenuButtonItem(
          kind: ContextMenuButtonKind.share,
          onPressed: () {
            _editor.hideToolbar(false);
            _editor.shareSelection(SelectionChangedCause.toolbar);
          },
        ),
      if (hasText && AndroidTextMenu.isSupported)
        for (final action in EditorTextMenu._processTextActions)
          ContextMenuButtonItem(
            label: action.label,
            onPressed: () => _processSelection(action, selection, selected),
          ),
    ];
  }

  bool _keeps(
    ContextMenuButtonItem item,
    TextSelection selection, {
    required bool isApple,
  }) {
    final kind = item.kind;
    if (selection.isCollapsed &&
        (kind == ContextMenuButtonKind.cut ||
            kind == ContextMenuButtonKind.copy)) {
      return false;
    }
    return !(isApple &&
        !selection.isCollapsed &&
        kind == ContextMenuButtonKind.selectAll);
  }

  /// Another app works on the selection and may send back new text for it.
  Future<void> _processSelection(
    ProcessTextAction action,
    TextSelection selection,
    String selected,
  ) async {
    final controller = _editor.controller;
    final isReadOnly = controller.readOnly;
    final result = await _processText.processTextAction(
      action.id,
      selected,
      isReadOnly,
    );
    if (!_editor.mounted) return;
    if (result != null &&
        !isReadOnly &&
        controller.selection == selection &&
        controller.document.length > selection.end) {
      controller.replaceText(
        selection.start,
        selection.end - selection.start,
        result,
        TextSelection.collapsed(offset: selection.start + result.length),
      );
    }
    _editor.hideToolbar();
  }

  /// Back also drops the selection.
  void _onAndroidHide({required bool isBack}) {
    if (!isBack) {
      _editor.hideToolbar(false);
      return;
    }
    final offset = _editor.textEditingValue.selection.extentOffset;
    _editor.controller.updateSelection(
      TextSelection.collapsed(offset: offset),
      ChangeSource.local,
    );
    _editor.hideToolbar();
  }
}

/// Opens Apple's menu again once the touch that closed it is up and the note
/// has stopped: after a scroll that kept the selection, or a handle drag that
/// changed it. iOS closes the menu at any touch outside it.
class EditorMenuReopener {
  EditorMenuReopener({
    required this.isScrolling,
    required this.selection,
    required this.open,
  }) {
    GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
  }

  final ValueGetter<ValueListenable<bool>?> isScrolling;
  final ValueGetter<TextSelection> selection;
  final VoidCallback open;

  var _touches = 0;
  TextSelection? _closed;
  ValueListenable<bool>? _scrolling;
  var _hasScrolled = false;

  void dispose() {
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    _forget();
  }

  /// For [EditorTextMenu.onClosedByIos].
  void closedByIos() {
    _forget();
    if (_touches == 0) return;
    _closed = selection();
    _scrolling = isScrolling()?..addListener(_onScrolling);
  }

  void _onPointer(PointerEvent event) {
    if (event is PointerDownEvent) {
      _touches++;
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      if (_touches > 0) _touches--;
      _settle();
    }
  }

  void _onScrolling() {
    if (_scrolling?.value ?? false) {
      _hasScrolled = true;
    } else {
      _settle();
    }
  }

  void _settle() {
    final closed = _closed;
    if (closed == null || _touches > 0 || (_scrolling?.value ?? false)) return;
    final hasScrolled = _hasScrolled;
    _forget();
    final now = selection();
    // A tap that moves the caret leaves no range.
    final isHandleDrag = !now.isCollapsed && now != closed;
    if (isHandleDrag || (hasScrolled && now == closed)) open();
  }

  void _forget() {
    _scrolling?.removeListener(_onScrolling);
    _scrolling = null;
    _closed = null;
    _hasScrolled = false;
  }
}
