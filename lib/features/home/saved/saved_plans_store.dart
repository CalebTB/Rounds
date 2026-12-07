import 'saved_plans.dart';

/// Where Home's saved plans are kept on the phone, one copy per person per
/// group (Sprint 15; per group since Sprint 16): read at start and when
/// Home can't load, written each time Home loads, cleared for one group
/// when the person leaves it or is removed, and for all their groups at
/// sign-out and Delete account. One group's plans are never read as
/// another's.
abstract interface class SavedPlansStore {
  /// [personId]'s saved plans for [groupId], or null when there are none
  /// or they can't be read.
  Future<SavedPlans?> read(String personId, String groupId);

  /// Keeps [plans] for their person and group, in place of any before.
  Future<void> write(SavedPlans plans);

  /// Forgets [personId]'s saved plans for [groupId], or for every group
  /// when [groupId] is null, and only theirs.
  Future<void> clear(String personId, {String? groupId});
}
