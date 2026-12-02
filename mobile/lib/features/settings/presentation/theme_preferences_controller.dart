import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/app_bootstrap.dart';
import '../../../core/platform/system_appearance.dart';
import '../../../core/storage/preferences_repository.dart';
import '../../../core/theme/display_density.dart';

part 'theme_preferences_controller.g.dart';

@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  @override
  ThemeMode build() {
    final mode = ref.watch(appBootstrapProvider).themeMode;
    unawaited(SystemAppearance.apply(mode));
    return mode;
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    unawaited(SystemAppearance.apply(mode));
    final repository = ref.read(preferencesRepositoryProvider);
    await repository.setThemeMode(mode.name);
  }
}

@Riverpod(keepAlive: true)
class DisplayDensityController extends _$DisplayDensityController {
  @override
  DisplayDensity build() => ref.watch(appBootstrapProvider).displayDensity;

  Future<void> setDensity(DisplayDensity density) async {
    state = density;
    final repository = ref.read(preferencesRepositoryProvider);
    await repository.setDisplayDensity(density.name);
  }
}
