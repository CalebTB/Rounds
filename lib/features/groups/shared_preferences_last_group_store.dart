import 'package:shared_preferences/shared_preferences.dart';

import 'last_group_store.dart';

/// [LastGroupStore] in `shared_preferences`, under `last_group:<person id>`,
/// and the one-off under `last_one_off:<person id>`. A reinstall clears
/// them.
class SharedPreferencesLastGroupStore implements LastGroupStore {
  const SharedPreferencesLastGroupStore();

  /// The key of [personId]'s last selected group.
  static String keyFor(String personId) => '$_prefix$personId';

  static const _prefix = 'last_group:';

  /// The key of [personId]'s one-off.
  static String oneOffKeyFor(String personId) => '$_oneOffPrefix$personId';

  static const _oneOffPrefix = 'last_one_off:';

  @override
  Future<String?> read(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyFor(personId));
  }

  @override
  Future<void> write(String personId, String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFor(personId), groupId);
  }

  @override
  Future<void> clear(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyFor(personId));
  }

  @override
  Future<String?> readOneOff(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(oneOffKeyFor(personId));
  }

  @override
  Future<void> writeOneOff(String personId, String eventId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(oneOffKeyFor(personId), eventId);
  }

  @override
  Future<void> clearOneOff(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(oneOffKeyFor(personId));
  }
}
