import '../../core/theme/theme.dart';

/// The themes one person's groups wore on this phone when it last knew, by
/// the group's id. A group in the app's own look is left out.
typedef KeptGroupThemes = ({String? personId, Map<String, GroupTheme> themes});

/// A phone that keeps nothing.
const KeptGroupThemes noKeptGroupThemes = (personId: null, themes: {});

/// The phone's own copy of what each group wears, so Rounds opens in the
/// group's theme before the server has answered (themes-1). One person's at
/// a time.
abstract interface class GroupThemeMemory {
  /// What is kept, and whose it is. [noKeptGroupThemes] when nothing is.
  Future<KeptGroupThemes> read();

  /// Keeps [themes] for [personId] in place of what was kept.
  Future<void> keep(String personId, Map<String, GroupTheme> themes);

  /// Forgets what is kept for [personId]. Someone else's stays.
  Future<void> forget(String personId);
}
