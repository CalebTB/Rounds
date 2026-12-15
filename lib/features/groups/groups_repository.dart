import 'group_summary.dart';

/// The signed-in person's groups (Sprint 16), for the group selector.
abstract interface class GroupsRepository {
  /// Their active groups, oldest joined first (`my_groups()`). Throws when
  /// the server can't be reached.
  Future<List<GroupSummary>> myGroups();

  /// Mutes or unmutes [groupId]'s pushes for them
  /// (`set_group_muted(target_group_id, mute)`). Throws when the server
  /// can't be reached or refuses.
  Future<void> setMuted(String groupId, bool muted);

  /// Turns nudges down for them in [groupId], or back on
  /// (`set_group_nudges_off(target_group_id, off)`, nudges-1). Throws when the
  /// server can't be reached or refuses.
  Future<void> setNudgesOff(String groupId, bool off);
}
