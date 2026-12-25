/// Where the group a person last had selected is kept on the phone, one
/// per person, so the app opens on it next time (Sprint 16); and, apart
/// from it, the one-off they were inside when that was their last pick
/// (Sprint 17), so a launch reopens the one-off and leaving it goes back
/// to the group.
abstract interface class LastGroupStore {
  /// The id of [personId]'s last selected group, or null when there is
  /// none or it can't be read.
  Future<String?> read(String personId);

  /// Keeps [groupId] as [personId]'s last selected group.
  Future<void> write(String personId, String groupId);

  /// Forgets [personId]'s last selected group.
  Future<void> clear(String personId);

  /// The event id of the one-off [personId] was last inside, or null when
  /// their last pick was a group, or it can't be read.
  Future<String?> readOneOff(String personId);

  /// Keeps [eventId] as the one-off [personId] is inside.
  Future<void> writeOneOff(String personId, String eventId);

  /// Forgets the one-off: [personId]'s last pick is a group again.
  Future<void> clearOneOff(String personId);
}

/// Keeps nothing: the store an app started without `main.dart`'s override
/// has, so no test waits on the phone's storage unless it brings its own.
class NoLastGroupStore implements LastGroupStore {
  const NoLastGroupStore();

  @override
  Future<String?> read(String personId) async => null;

  @override
  Future<void> write(String personId, String groupId) async {}

  @override
  Future<void> clear(String personId) async {}

  @override
  Future<String?> readOneOff(String personId) async => null;

  @override
  Future<void> writeOneOff(String personId, String eventId) async {}

  @override
  Future<void> clearOneOff(String personId) async {}
}
