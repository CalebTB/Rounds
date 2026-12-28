import '../../core/theme/theme.dart';

/// The themes the owners of the signed-in person's groups picked, kept on
/// the server (themes-1).
abstract interface class GroupThemeRepository {
  /// Each group's pick, by the group's id: every group the signed-in
  /// person is in whose owner has picked one, with Rounds+ now or not. A
  /// group nobody has picked for is left out.
  Future<Map<String, GroupTheme>> read();

  /// Picks [theme] for the group with [groupId]. The server refuses anyone
  /// but the owner, and a group without Rounds+.
  Future<void> set(String groupId, GroupTheme theme);

  /// Fires each time a pick the person can read changes, and when the
  /// phone starts, or starts again, to hear them: a pick may have changed
  /// meanwhile. It says only that one did; [read] says what it is now.
  Stream<void> changes();
}
