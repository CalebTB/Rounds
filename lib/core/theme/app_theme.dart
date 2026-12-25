import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

import 'generated/app_colors.dart';
import 'generated/app_shadows.dart';
import 'generated/app_text_styles.dart';
import 'generated/group_theme.dart';
import 'generated/group_theme_colors.dart';
import 'generated/group_theme_shadows.dart';
import 'system_bars.dart';

/// Builds the app's ThemeData from the generated tokens.
///
/// Two themes from the same token names, light and dark (Sprint 14). The
/// app follows the phone's setting; the launch and Welcome screens, the QR
/// tile and photos keep [light] in both (`KeepLight`). A group with
/// Rounds+ can wear one of four themes over the same names ([of]). The
/// page transition (Motion 10) lives with the motion widgets; the app
/// applies it with
/// `copyWith(pageTransitionsTheme: appPageTransitions)`, so the theme
/// imports nothing from the widgets.
abstract final class AppTheme {
  /// The app's own look, light and dark.
  static ThemeData get light => of(GroupTheme.original, Brightness.light);

  static ThemeData get dark => of(GroupTheme.original, Brightness.dark);

  /// The look a group wears (themes-1): the same token names again, with
  /// the theme's colours and shadows. The phone's own pieces follow light
  /// and dark only, since every theme's light ground is light and its
  /// dark ground dark. Each is built once for the platform it runs on.
  static ThemeData of(GroupTheme theme, Brightness brightness) =>
      _built[(theme, brightness, defaultTargetPlatform)] ??= _build(
        GroupThemeColors.of(theme, brightness),
        GroupThemeShadows.of(theme, brightness),
        brightness == Brightness.light ? SystemLook.light : SystemLook.dark,
        brightness,
      );

  static final _built = <(GroupTheme, Brightness, TargetPlatform), ThemeData>{};

  static ThemeData _build(
    AppColors c,
    AppShadows s,
    SystemLook look,
    Brightness brightness,
  ) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.plum,
      onPrimary: c.onPlum,
      secondary: c.coral,
      onSecondary: c.onCoral,
      error: c.danger,
      onError: c.onDanger,
      surface: c.surface,
      onSurface: c.text,
      onSurfaceVariant: c.textMuted,
      surfaceContainerHighest: c.fill,
      outline: c.outline,
      outlineVariant: c.border,
      scrim: c.scrim,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.border,
      splashFactory: NoSplash.splashFactory,
      textTheme: _textTheme(c),
      extensions: [c, s, look],
    );
  }

  /// Maps the named styles onto Material's slots, so stock widgets pick up
  /// the right style when a screen doesn't name one.
  static TextTheme _textTheme(AppColors c) {
    return const TextTheme(
      displayLarge: AppTextStyles.amount,
      headlineLarge: AppTextStyles.largeTitle,
      headlineMedium: AppTextStyles.title1,
      headlineSmall: AppTextStyles.title2,
      titleLarge: AppTextStyles.title2,
      titleMedium: AppTextStyles.headline,
      titleSmall: AppTextStyles.calloutStrong,
      bodyLarge: AppTextStyles.body,
      bodyMedium: AppTextStyles.body,
      bodySmall: AppTextStyles.footnote,
      labelLarge: AppTextStyles.calloutStrong,
      labelMedium: AppTextStyles.label,
      labelSmall: AppTextStyles.micro,
    ).apply(bodyColor: c.text, displayColor: c.text);
  }
}
