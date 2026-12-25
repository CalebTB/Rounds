// GENERATED from design/tokens.json and design/system/themes/themes.json
// by tool/generate_theme.dart.
// Do not edit. Change the theme file, then run: dart run tool/generate_theme.dart

import 'package:material_ui/material_ui.dart';

import 'app_shadows.dart';
import 'group_theme.dart';

/// The shadow tokens of each look a group can wear: the app's own shadows, cast
/// in the theme's ink where they were cast in the app's.
abstract final class GroupThemeShadows {
  /// The shadows of [theme], light or dark.
  static AppShadows of(GroupTheme theme, Brightness brightness) =>
      switch ((theme, brightness)) {
        (GroupTheme.original, Brightness.light) => AppShadows.light,
        (GroupTheme.original, Brightness.dark) => AppShadows.dark,
        (GroupTheme.ocean, Brightness.light) => oceanLight,
        (GroupTheme.ocean, Brightness.dark) => oceanDark,
        (GroupTheme.forest, Brightness.light) => forestLight,
        (GroupTheme.forest, Brightness.dark) => forestDark,
        (GroupTheme.sunset, Brightness.light) => sunsetLight,
        (GroupTheme.sunset, Brightness.dark) => sunsetDark,
        (GroupTheme.mono, Brightness.light) => monoLight,
        (GroupTheme.mono, Brightness.dark) => monoDark,
      };

  /// Ocean, light.
  static const oceanLight = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x2608263B), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x3308263B), offset: Offset(0, 10), blurRadius: 30),
    ],
  );

  /// Ocean, dark.
  static const oceanDark = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x80000000), offset: Offset(0, 10), blurRadius: 30),
    ],
  );

  /// Forest, light.
  static const forestLight = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x2616291D), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x3316291D), offset: Offset(0, 10), blurRadius: 30),
    ],
  );

  /// Forest, dark.
  static const forestDark = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x80000000), offset: Offset(0, 10), blurRadius: 30),
    ],
  );

  /// Sunset, light.
  static const sunsetLight = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x263A1709), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x333A1709), offset: Offset(0, 10), blurRadius: 30),
    ],
  );

  /// Sunset, dark.
  static const sunsetDark = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x80000000), offset: Offset(0, 10), blurRadius: 30),
    ],
  );

  /// Mono, light.
  static const monoLight = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x26111113), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x33111113), offset: Offset(0, 10), blurRadius: 30),
    ],
  );

  /// Mono, dark.
  static const monoDark = AppShadows(
    shadowControl: [
      BoxShadow(color: Color(0x66000000), offset: Offset(0, 1), blurRadius: 3),
    ],
    shadowFloat: [
      BoxShadow(color: Color(0x80000000), offset: Offset(0, 10), blurRadius: 30),
    ],
  );
}
