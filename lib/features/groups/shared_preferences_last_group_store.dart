import 'package:shared_preferences/shared_preferences.dart';

import 'last_group_store.dart';

/// [LastGroupStore] in `shared_preferences`, under `last_group:<person id>`.
/// A reinstall clears it.
class SharedPreferencesLastGroupStore implements LastGroupStore {
  const SharedPreferencesLastGroupStore();

  /// The key of [personId]'s last selected group.
  static String keyFor(String personId) => '$_prefix$personId';

  static const _prefix = 'last_group:';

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
}
