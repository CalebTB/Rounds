import '../theme/theme.dart';

/// Says which theme a group wears: the one seam between the themes and
/// wherever a group's pick is kept (themes-1).
///
/// What it answers shows at once, with the crossfade
/// (`GroupThemeFade`), so the one behind `groupThemeSourceProvider`
/// answers from what is already on the phone and never waits.
abstract interface class GroupThemeSource {
  /// The theme the group with [groupId] wears now.
  ///
  /// [GroupTheme.original] for a group whose owner has picked none, for
  /// a free group and one whose Rounds+ has lapsed, whatever was picked
  /// for it, and for a group this phone knows nothing about yet.
  GroupTheme themeOf(String groupId);
}

/// Every group in the app's own look: the source until a group's pick is
/// kept somewhere.
class NoGroupThemes implements GroupThemeSource {
  const NoGroupThemes();

  @override
  GroupTheme themeOf(String groupId) => GroupTheme.original;
}
