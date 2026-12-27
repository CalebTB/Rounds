import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'places_memory.dart';
import 'recent_place.dart';

/// A group's recent places kept on the phone through `shared_preferences`:
/// iPhone's user defaults, Android's shared preferences. Two keys for each
/// person and group, each holding JSON: the places as last read, and the
/// ones removed with when. Anything that can't be read counts as not
/// there, so a reinstall or a new phone starts afresh.
class PrefsPlacesMemory implements PlacesMemory {
  const PrefsPlacesMemory();

  /// The key of the places last read.
  static String placesKey(String personId, String groupId) =>
      'places_recent.$personId.$groupId';

  /// The key of the places removed.
  static String removedKey(String personId, String groupId) =>
      'places_removed.$personId.$groupId';

  @override
  Future<List<RecentPlace>?> places(String personId, String groupId) async {
    final rows = _decoded(
      (await SharedPreferences.getInstance()).getString(
        placesKey(personId, groupId),
      ),
    );
    if (rows is! List<dynamic>) return null;
    return [for (final row in rows) ?RecentPlace.fromJson(row)];
  }

  @override
  Future<void> remember(
    String personId,
    String groupId,
    List<RecentPlace> places,
  ) async {
    await (await SharedPreferences.getInstance()).setString(
      placesKey(personId, groupId),
      jsonEncode([for (final place in places) place.toJson()]),
    );
  }

  @override
  Future<Map<String, DateTime>> removed(String personId, String groupId) async {
    final rows = _decoded(
      (await SharedPreferences.getInstance()).getString(
        removedKey(personId, groupId),
      ),
    );
    if (rows is! Map<String, dynamic>) return {};
    return {
      for (final MapEntry(:key, :value) in rows.entries)
        key: ?DateTime.tryParse('$value'),
    };
  }

  @override
  Future<void> remove(
    String personId,
    String groupId,
    String placeKey,
    DateTime at,
  ) async {
    final now = await removed(personId, groupId);
    now[placeKey] = at;
    await _keep(personId, groupId, now);
  }

  @override
  Future<void> restore(String personId, String groupId, String placeKey) async {
    final now = await removed(personId, groupId);
    if (now.remove(placeKey) == null) return;
    await _keep(personId, groupId, now);
  }

  Future<void> _keep(
    String personId,
    String groupId,
    Map<String, DateTime> removed,
  ) async {
    await (await SharedPreferences.getInstance()).setString(
      removedKey(personId, groupId),
      jsonEncode({
        for (final MapEntry(:key, :value) in removed.entries)
          key: value.toUtc().toIso8601String(),
      }),
    );
  }

  static Object? _decoded(String? stored) {
    if (stored == null) return null;
    try {
      return jsonDecode(stored);
    } on FormatException {
      return null;
    }
  }
}
