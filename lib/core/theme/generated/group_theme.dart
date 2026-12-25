// GENERATED from design/tokens.json and design/system/themes/themes.json
// by tool/generate_theme.dart.
// Do not edit. Change the theme file, then run: dart run tool/generate_theme.dart

/// The look a group wears: the app's own, or one of the themes its owner can
/// pick with Rounds+. Each has a light and a dark side, with the same token
/// names (`GroupThemeColors`, `GroupThemeShadows`, `AppTheme.of`).
enum GroupTheme {
  /// The app's own look, from tokens.json: what a group wears until its owner
  /// picks a theme, and what a free group wears.
  original,

  /// Ocean. Deep blue on a sky blue page, with a sandy accent.
  ocean,

  /// Forest. Dark green on a sage page with cream cards, with a clay accent.
  forest,

  /// Sunset. Burnt orange on a peach page, with a pink accent.
  sunset,

  /// Mono. Black on a white page with gray cards. In dark, white and mid gray
  /// on black.
  mono,
  ;

  /// The look named [id], as a group's setting keeps it. [original] for none,
  /// and for a name this build doesn't know, so an older app shows a newer
  /// theme as the app's own look.
  static GroupTheme named(String? id) =>
      values.firstWhere((look) => look.name == id, orElse: () => original);
}
