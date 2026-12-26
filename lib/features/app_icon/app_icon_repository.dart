/// What the app icon picker asks the server: which groups have Rounds+.
abstract interface class AppIconRepository {
  /// Those of [groupIds] that have Rounds+ right now, Apple's grace days
  /// included. Throws when the server can't be asked.
  Future<Set<String>> groupsWithPlus(List<String> groupIds);
}
