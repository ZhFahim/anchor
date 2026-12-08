import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The text a menu belongs to, so Android can recognize what is selected.
class AndroidTextMenuField {
  const AndroidTextMenuField({
    required this.identity,
    required this.readValue,
    this.onSmartSelection,
  });

  /// The field's state, to tell a new selection from a handle drag.
  final State identity;

  final ValueGetter<TextEditingValue> readValue;

  /// Widens a new one-word selection to what Android recognizes, such as a
  /// whole phone number or address.
  final ValueChanged<TextSelection>? onSmartSelection;
}

/// Android's own floating text menu, drawn by Android over the app.
class AndroidTextMenu extends StatefulWidget {
  const AndroidTextMenu({
    super.key,
    required this.anchor,
    required this.buttonItems,
    this.field,
    this.onSystemHide,
  });

  factory AndroidTextMenu.editableText({
    Key? key,
    required EditableTextState editableTextState,
  }) {
    final (:startGlyphHeight, :endGlyphHeight) = editableTextState
        .getGlyphHeights();
    final value = editableTextState.textEditingValue;
    return AndroidTextMenu(
      key: key,
      anchor: TextSelectionToolbarAnchors.getSelectionRect(
        editableTextState.renderEditable,
        startGlyphHeight,
        endGlyphHeight,
        editableTextState.renderEditable.getEndpointsForSelection(
          value.selection,
        ),
      ),
      buttonItems: editableTextState.contextMenuButtonItems,
      field: editableTextState.widget.obscureText
          ? null
          : AndroidTextMenuField(
              identity: editableTextState,
              readValue: () => editableTextState.textEditingValue,
              onSmartSelection: (selection) =>
                  editableTextState.userUpdateTextEditingValue(
                    editableTextState.textEditingValue.copyWith(
                      selection: selection,
                    ),
                    SelectionChangedCause.longPress,
                  ),
            ),
      onSystemHide: ({required isBack}) {
        if (!isBack) {
          editableTextState.hideToolbar(false);
          return;
        }
        final current = editableTextState.textEditingValue;
        editableTextState.userUpdateTextEditingValue(
          current.copyWith(
            selection: TextSelection.collapsed(
              offset: current.selection.extentOffset,
            ),
          ),
          SelectionChangedCause.toolbar,
        );
        editableTextState.hideToolbar();
      },
    );
  }

  /// The selection, in global logical pixels.
  final Rect anchor;
  final List<ContextMenuButtonItem> buttonItems;

  /// The text, for Android's actions such as Call for a phone number. Left
  /// out for hidden text such as passwords.
  final AndroidTextMenuField? field;

  /// Called when Android closes the menu itself; [isBack] for Back.
  final void Function({required bool isBack})? onSystemHide;

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  State<AndroidTextMenu> createState() => _AndroidTextMenuState();
}

class _AndroidTextMenuState extends State<AndroidTextMenu> {
  /// Characters sent on each side of the selection.
  static const _contextLength = 120;

  /// The selection each field last showed a menu for or left one with.
  static final _lastSelections = Expando<TextSelection>('text menu');

  static final _whitespace = RegExp(r'\s');

  String? _lastSent;
  TextSelection? _decidedSelection;
  bool _shouldSuggest = false;
  int _contextOffset = 0;

  @override
  void dispose() {
    final field = widget.field;
    if (field != null && field.identity.mounted) {
      _lastSelections[field.identity] = field.readValue().selection;
    }
    _TextMenuChannel.hide(this);
    super.dispose();
  }

  void _onItemClicked(int index) {
    if (index < widget.buttonItems.length) {
      widget.buttonItems[index].onPressed?.call();
    }
  }

  void _onSmartSelection(int start, int end) {
    final field = widget.field;
    final select = field?.onSmartSelection;
    if (field == null || select == null) return;
    final selection = TextSelection(
      baseOffset: _contextOffset + start,
      extentOffset: _contextOffset + end,
    );
    _lastSelections[field.identity] = selection;
    _decidedSelection = selection;
    _shouldSuggest = false;
    select(selection);
  }

  /// Whether [value] holds one word the user just selected, not a selection
  /// they moved a handle of.
  bool _isNewWord(TextEditingValue value, TextSelection? previous) {
    final selection = value.selection;
    if (!selection.isValid || selection.isCollapsed) return false;
    final selected = selection.textInside(value.text);
    if (selected.trim().isEmpty || selected.contains(_whitespace)) {
      return false;
    }
    if (previous == null || !previous.isValid || previous.isCollapsed) {
      return true;
    }
    return previous.start != selection.start && previous.end != selection.end;
  }

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    final anchor = widget.anchor;
    final arguments = <String, Object?>{
      'left': anchor.left * pixelRatio,
      'top': anchor.top * pixelRatio,
      'right': anchor.right * pixelRatio,
      'bottom': anchor.bottom * pixelRatio,
      'items': [
        for (final item in widget.buttonItems)
          {
            'title': AdaptiveTextSelectionToolbar.getButtonLabel(context, item),
            'kind': item.kind.name,
          },
      ],
    };

    final field = widget.field;
    if (field != null) {
      final value = field.readValue();
      final selection = value.selection;
      if (selection != _decidedSelection) {
        _shouldSuggest =
            field.onSmartSelection != null &&
            _isNewWord(value, _lastSelections[field.identity]);
        _decidedSelection = selection;
        _lastSelections[field.identity] = selection;
      }
      if (selection.isValid && !selection.isCollapsed) {
        final text = value.text;
        final from = math.max(0, selection.start - _contextLength);
        final to = math.min(text.length, selection.end + _contextLength);
        _contextOffset = from;
        arguments['context'] = text.substring(from, to);
        arguments['contextStart'] = selection.start - from;
        arguments['contextEnd'] = selection.end - from;
        arguments['shouldSuggest'] = _shouldSuggest;
      }
    }

    // An empty menu would still take the next Back.
    if (widget.buttonItems.isEmpty) {
      _lastSent = null;
      _TextMenuChannel.hide(this);
      return const SizedBox.shrink();
    }
    final encoded = jsonEncode(arguments);
    if (encoded != _lastSent || !_TextMenuChannel.isOwner(this)) {
      _lastSent = encoded;
      _TextMenuChannel.show(this, arguments);
    }
    return const SizedBox.shrink();
  }
}

/// One menu shows at a time; the newest owns it.
abstract final class _TextMenuChannel {
  static const _channel = MethodChannel('anchor/text_menu');
  static _AndroidTextMenuState? _owner;
  static int _menuId = 0;
  static bool _isListening = false;

  static bool isOwner(_AndroidTextMenuState state) => _owner == state;

  static void show(_AndroidTextMenuState owner, Map<String, Object?> args) {
    if (!_isListening) {
      _isListening = true;
      _channel.setMethodCallHandler(_handle);
    }
    _owner = owner;
    _menuId++;
    _send('show', {...args, 'menuId': _menuId});
  }

  static void hide(_AndroidTextMenuState owner) {
    if (_owner != owner) return;
    _owner = null;
    _send('hide');
  }

  static Future<void> _send(String method, [Object? args]) async {
    try {
      await _channel.invokeMethod<void>(method, args);
    } on MissingPluginException {
      return;
    }
  }

  static Future<void> _handle(MethodCall call) async {
    final args = call.arguments as Map<Object?, Object?>;
    if (args['menuId'] != _menuId) return;
    final owner = _owner;
    if (owner == null || !owner.mounted) return;
    switch (call.method) {
      case 'onItemClicked':
        owner._onItemClicked(args['index']! as int);
      case 'onSmartSelection':
        owner._onSmartSelection(args['start']! as int, args['end']! as int);
      case 'onSystemHide':
        _owner = null;
        owner.widget.onSystemHide?.call(isBack: args['isBack'] == true);
    }
  }
}
