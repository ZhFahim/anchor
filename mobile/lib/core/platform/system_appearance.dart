import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../logging/app_logger.dart';
import '../logging/log_tags.dart';

/// Tells Android and iOS the app's own light or dark choice, so the menus and
/// sheets they draw for the app match it.
abstract final class SystemAppearance {
  static const _channel = MethodChannel('anchor/appearance');

  static Future<void> apply(ThemeMode mode) async {
    try {
      await _channel.invokeMethod<void>('setThemeMode', mode.name);
    } on MissingPluginException {
      return;
    } on PlatformException catch (e) {
      AppLogger.instance.warn(
        LogTags.settings,
        'theme not passed on: ${e.message}',
      );
    }
  }
}
