import 'package:material_ui/material_ui.dart';

import 'generated/app_colors.dart';
import 'generated/app_shadows.dart';
import 'generated/app_text_styles.dart';
import 'system_bars.dart';

/// Builds the app's ThemeData from the generated tokens.
///
/// Two themes from the same token names, light and dark (Sprint 14). The
/// app follows the phone's setting; the launch and Welcome screens, the QR
/// tile and photos keep [light] in both (`KeepLight`). The page transition (Motion 10) lives with the motion
/// widgets; the app applies it with
/// `copyWith(pageTransitionsTheme: appPageTransitions)`, so the theme
/// imports nothing from the widgets.
abstract final class AppTheme {
  static ThemeData get light => _build(
    AppColors.light,
    AppShadows.light,
    SystemLook.light,
    Brightness.light,
  );

  static ThemeData get dark =>
      _build(AppColors.dark, AppShadows.dark, SystemLook.dark, Brightness.dark);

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
