import 'group_summary.dart';

/// Where the last list of a person's groups is kept on the phone, so the
/// group selector opens offline with what was last saved (Sprint 16).
abstract interface class SavedGroupsStore {
  /// [personId]'s saved groups, or null when there are none or they can't
  /// be read.
  Future<List<GroupSummary>?> read(String personId);

  /// Keeps [groups] for [personId], in place of any before.
  Future<void> write(String personId, List<GroupSummary> groups);

  /// Forgets [personId]'s saved groups.
  Future<void> clear(String personId);
}
