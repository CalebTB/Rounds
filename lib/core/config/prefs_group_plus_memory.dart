import 'package:shared_preferences/shared_preferences.dart';

import 'group_plus_memory.dart';

/// [GroupPlusMemory] through `shared_preferences`: iPhone's user defaults,
/// Android's shared preferences. One key a person and group,
/// `group_plus.<personId>.<groupId>`, holding a yes or a no. Ids are
/// UUIDs, so a key never reads as another's.
class PrefsGroupPlusMemory implements GroupPlusMemory {
  const PrefsGroupPlusMemory();

  static const _prefix = 'group_plus.';

  /// The start of every key kept for [personId].
  static String keysOf(String personId) => '$_prefix$personId.';

  /// The key for [personId]'s [groupId].
  static String keyFor(String personId, String groupId) =>
      '${keysOf(personId)}$groupId';

  @override
  Future<bool?> read({
    required String personId,
    required String groupId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(keyFor(personId, groupId));
  }

  @override
  Future<void> remember({
    required String personId,
    required String groupId,
    required bool hasPlus,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final own = keysOf(personId);
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_prefix) && !key.startsWith(own)) {
        await prefs.remove(key);
      }
    }
    await prefs.setBool(keyFor(personId, groupId), hasPlus);
  }

  @override
  Future<void> forget(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    final own = keysOf(personId);
    for (final key in prefs.getKeys()) {
      if (key.startsWith(own)) await prefs.remove(key);
    }
  }
}
