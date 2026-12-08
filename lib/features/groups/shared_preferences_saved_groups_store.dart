import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'group_summary.dart';
import 'group_summary_json.dart';
import 'saved_groups_store.dart';

/// [SavedGroupsStore] in `shared_preferences`: one JSON list per person,
/// under `my_groups:<person id>`. A reinstall clears them.
class SharedPreferencesSavedGroupsStore implements SavedGroupsStore {
  const SharedPreferencesSavedGroupsStore();

  /// The key of [personId]'s saved groups.
  static String keyFor(String personId) => '$_prefix$personId';

  static const _prefix = 'my_groups:';

  @override
  Future<List<GroupSummary>?> read(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(keyFor(personId));
    if (text == null) return null;
    try {
      return [
        for (final row in jsonDecode(text) as List<dynamic>)
          GroupSummaryJson.fromJson(row as Map<String, dynamic>),
      ];
    } on Object {
      // A copy this version can't read is no copy.
      return null;
    }
  }

  @override
  Future<void> write(String personId, List<GroupSummary> groups) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      keyFor(personId),
      jsonEncode([for (final group in groups) GroupSummaryJson.toJson(group)]),
    );
  }

  @override
  Future<void> clear(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyFor(personId));
  }
}
