import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Apple's own edit menu for text that isn't an [EditableText], such as the
/// note editor. Like [SystemContextMenu], it needs the text's input
/// connection, so read-only text can't show it.
class IOSTextMenu extends StatefulWidget {
  const IOSTextMenu({
    super.key,
    required this.anchor,
    required this.items,
    this.onSystemHide,
    this.onCopied,
  });

  /// The selection, in global logical pixels.
  final Rect anchor;

  /// Empty hides the menu.
  final List<IOSSystemContextMenuItem> items;

  /// Called when iOS closes the menu itself, such as on a tap elsewhere.
  final VoidCallback? onSystemHide;

  /// Called when the menu's Copy or Cut has put the selection on the
  /// clipboard.
  final VoidCallback? onCopied;

  /// Whether one of these menus is on screen now.
  static bool get isVisible => _IOSTextMenuState._isVisible;

  /// Whether one of these menus is on screen and the clipboard still holds
  /// what the last Copy or Cut in one put there.
  static bool get holdsLastCopy {
    final copied = _IOSTextMenuState._clipboardAfterCopy;
    return isVisible &&
        copied != null &&
        copied == _IOSTextMenuState._clipboardWhenShown;
  }

  @visibleForTesting
  static void resetForTesting() {
    _IOSTextMenuState._clipboardWhenShown = null;
    _IOSTextMenuState._clipboardAfterCopy = null;
  }

  @override
  State<IOSTextMenu> createState() => _IOSTextMenuState();
}

class _IOSTextMenuState extends State<IOSTextMenu> {
  /// One controller for every menu: a menu built again replaces the old one
  /// before the old one is gone, which two controllers can't do.
  static final _controller = SystemContextMenuController(
    onSystemHide: _onSystemHide,
  );
  static const _clipboard = MethodChannel('anchor/clipboard');
  static _IOSTextMenuState? _owner;
  static bool _isVisible = false;

  /// The clipboard's change count when the menu on screen opened, and right
  /// after the last Copy or Cut in one of these menus.
  static int? _clipboardWhenShown;
  static int? _clipboardAfterCopy;

  static void _onSystemHide() {
    _isVisible = false;
    final menu = _owner?.widget;
    menu?.onSystemHide?.call();
    final before = _clipboardWhenShown;
    unawaited(
      _readClipboard().then((after) {
        // Only Copy and Cut change the clipboard while the menu is open.
        if (before == null || after == null || after == before) return;
        _clipboardAfterCopy = after;
        menu?.onCopied?.call();
      }),
    );
  }

  static Future<int?> _readClipboard() async {
    try {
      return await _clipboard.invokeMethod<int>('changeCount');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  void dispose() {
    if (_owner == this) _hide();
    super.dispose();
  }

  void _hide() {
    _owner = null;
    if (!_isVisible) return;
    _isVisible = false;
    unawaited(_controller.hide());
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) {
      if (_owner == this) _hide();
    } else {
      final localizations = WidgetsLocalizations.of(context);
      _owner = this;
      if (!_isVisible) {
        _isVisible = true;
        _clipboardWhenShown = null;
        unawaited(
          _readClipboard().then((count) => _clipboardWhenShown = count),
        );
      }
      unawaited(
        _controller.showWithItems(widget.anchor, [
          for (final item in widget.items) item.getData(localizations),
        ]),
      );
    }
    return const SizedBox.shrink();
  }
}
