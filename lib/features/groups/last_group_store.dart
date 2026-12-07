/// Where the group a person last had selected is kept on the phone, one
/// per person, so the app opens on it next time (Sprint 16).
abstract interface class LastGroupStore {
  /// The id of [personId]'s last selected group, or null when there is
  /// none or it can't be read.
  Future<String?> read(String personId);

  /// Keeps [groupId] as [personId]'s last selected group.
  Future<void> write(String personId, String groupId);

  /// Forgets [personId]'s last selected group.
  Future<void> clear(String personId);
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
}
