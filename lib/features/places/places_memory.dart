import 'recent_place.dart';

/// What this phone keeps about a group's recent places, for one person:
/// the places as they were last read, so the Where sheet opens on them at
/// once and with no connection, and the ones the person took off their
/// list (V2WhereRemoved). Removing is on this phone only: nothing on the
/// server changes, and nobody else's list does.
///
/// Kept for each person and group, so someone else signing in on the
/// phone starts with their own.
abstract interface class PlacesMemory {
  /// The group's places as last read, newest first, or null when they
  /// have never been read on this phone.
  Future<List<RecentPlace>?> places(String personId, String groupId);

  /// Keeps [places] for the next time.
  Future<void> remember(
    String personId,
    String groupId,
    List<RecentPlace> places,
  );

  /// The places taken off the list, by `RecentPlace.key`, each with when.
  /// A place stays off until an event is made at it after that.
  Future<Map<String, DateTime>> removed(String personId, String groupId);

  /// Takes the place with [placeKey] off the list, as of [at].
  Future<void> remove(
    String personId,
    String groupId,
    String placeKey,
    DateTime at,
  );

  /// Puts the place with [placeKey] back on the list: Undo.
  Future<void> restore(String personId, String groupId, String placeKey);
}
