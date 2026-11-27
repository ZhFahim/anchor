// ignore_for_file: deprecated_member_use
import 'package:flutter/cupertino.dart' as legacy_cupertino;
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_localizations/flutter_localizations.dart'
    as legacy_l10n;
import 'package:material_ui/material_ui.dart';

class LegacyMaterialBridge extends StatelessWidget {
  const LegacyMaterialBridge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return legacy.Theme(
      data: legacyThemeOf(Theme.of(context)),
      child: Localizations.override(
        context: context,
        delegates: const [
          legacy_l10n.GlobalMaterialLocalizations.delegate,
          legacy_l10n.GlobalCupertinoLocalizations.delegate,
        ],
        child: child,
      ),
    );
  }
}

legacy.ThemeData legacyThemeOf(ThemeData theme) {
  final scheme = theme.colorScheme;
  final text = theme.textTheme;
  final selection = theme.textSelectionTheme;
  final cupertino = theme.cupertinoOverrideTheme;
  return legacy.ThemeData(
    platform: theme.platform,
    visualDensity: legacy.VisualDensity(
      horizontal: theme.visualDensity.horizontal,
      vertical: theme.visualDensity.vertical,
    ),
    colorScheme: legacy.ColorScheme(
      brightness: scheme.brightness,
      primary: scheme.primary,
      onPrimary: scheme.onPrimary,
      primaryContainer: scheme.primaryContainer,
      onPrimaryContainer: scheme.onPrimaryContainer,
      secondary: scheme.secondary,
      onSecondary: scheme.onSecondary,
      secondaryContainer: scheme.secondaryContainer,
      onSecondaryContainer: scheme.onSecondaryContainer,
      tertiary: scheme.tertiary,
      onTertiary: scheme.onTertiary,
      tertiaryContainer: scheme.tertiaryContainer,
      onTertiaryContainer: scheme.onTertiaryContainer,
      error: scheme.error,
      onError: scheme.onError,
      errorContainer: scheme.errorContainer,
      onErrorContainer: scheme.onErrorContainer,
      surface: scheme.surface,
      onSurface: scheme.onSurface,
      onSurfaceVariant: scheme.onSurfaceVariant,
      surfaceDim: scheme.surfaceDim,
      surfaceBright: scheme.surfaceBright,
      surfaceContainerLowest: scheme.surfaceContainerLowest,
      surfaceContainerLow: scheme.surfaceContainerLow,
      surfaceContainer: scheme.surfaceContainer,
      surfaceContainerHigh: scheme.surfaceContainerHigh,
      surfaceContainerHighest: scheme.surfaceContainerHighest,
      outline: scheme.outline,
      outlineVariant: scheme.outlineVariant,
      shadow: scheme.shadow,
      scrim: scheme.scrim,
      inverseSurface: scheme.inverseSurface,
      onInverseSurface: scheme.onInverseSurface,
      inversePrimary: scheme.inversePrimary,
      surfaceTint: scheme.surfaceTint,
    ),
    textTheme: legacy.TextTheme(
      displayLarge: text.displayLarge,
      displayMedium: text.displayMedium,
      displaySmall: text.displaySmall,
      headlineLarge: text.headlineLarge,
      headlineMedium: text.headlineMedium,
      headlineSmall: text.headlineSmall,
      titleLarge: text.titleLarge,
      titleMedium: text.titleMedium,
      titleSmall: text.titleSmall,
      bodyLarge: text.bodyLarge,
      bodyMedium: text.bodyMedium,
      bodySmall: text.bodySmall,
      labelLarge: text.labelLarge,
      labelMedium: text.labelMedium,
      labelSmall: text.labelSmall,
    ),
    scaffoldBackgroundColor: theme.scaffoldBackgroundColor,
    canvasColor: theme.canvasColor,
    splashFactory: legacy.NoSplash.splashFactory,
    splashColor: theme.splashColor,
    highlightColor: theme.highlightColor,
    hoverColor: theme.hoverColor,
    iconTheme: theme.iconTheme,
    textSelectionTheme: legacy.TextSelectionThemeData(
      cursorColor: selection.cursorColor,
      selectionColor: selection.selectionColor,
      selectionHandleColor: selection.selectionHandleColor,
    ),
    cupertinoOverrideTheme: cupertino == null
        ? null
        : legacy_cupertino.NoDefaultCupertinoThemeData(
            brightness: cupertino.brightness,
            primaryColor: cupertino.primaryColor,
            scaffoldBackgroundColor: cupertino.scaffoldBackgroundColor,
            barBackgroundColor: cupertino.barBackgroundColor,
          ),
  );
}
