import 'package:material_ui/material_ui.dart';

import 'android_text_menu.dart';

/// The platform's own text menu for a text field: Android's floating menu,
/// Apple's edit menu, or Flutter's drawing of it where neither can show.
Widget textMenuBuilder(
  BuildContext context,
  EditableTextState editableTextState,
) {
  if (AndroidTextMenu.isSupported) {
    return AndroidTextMenu.editableText(editableTextState: editableTextState);
  }
  if (SystemContextMenu.isSupportedByField(editableTextState)) {
    return SystemContextMenu.editableText(editableTextState: editableTextState);
  }
  return AdaptiveTextSelectionToolbar.editableText(
    editableTextState: editableTextState,
  );
}
