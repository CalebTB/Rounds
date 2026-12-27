import 'group_limits.dart';

/// A group's limits on the server (limits-1): the phone's one place to ask
/// what a group has. Only this knows the function and the table.
abstract interface class GroupLimitsRepository {
  /// What the group with [groupId] has right now, for one of its members.
  /// Throws when it can't be read, or the signed-in person isn't in the
  /// group.
  Future<GroupLimits> read(String groupId);

  /// Fires each time a group's Rounds+ may have changed: a purchase, a
  /// renewal, a refund or the test switch, heard live, and each time the
  /// listening joins, the first time and after a lost connection. It
  /// carries nothing: read again. It never fails; while it can't join it
  /// is quiet.
  ///
  /// Rounds+ that runs out by time writes nothing, so this stays quiet
  /// for it: read again when a screen opens too.
  Stream<void> passChanges();
}
