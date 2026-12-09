import 'package:shared_preferences/shared_preferences.dart';

import 'saved_plans.dart';
import 'saved_plans_json.dart';
import 'saved_plans_store.dart';

/// [SavedPlansStore] in `shared_preferences`, as chat's saved copies are:
/// one JSON value per person per group, under
/// `home_plans:<person id>:<group id>`. A reinstall clears them.
///
/// Sprint 15 kept one copy per person, under `home_plans:<person id>`: it
/// is read as its group's copy until that group's own is written, and
/// cleared with the rest.
class SharedPreferencesSavedPlansStore implements SavedPlansStore {
  const SharedPreferencesSavedPlansStore();

  /// The key of [personId]'s saved plans for [groupId].
  static String keyFor(String personId, String groupId) =>
      '${_personPrefix(personId)}$groupId';

  /// Sprint 15's key of [personId]'s one copy.
  static String oldKeyFor(String personId) => '$_prefix$personId';

  static const _prefix = 'home_plans:';

  static String _personPrefix(String personId) => '$_prefix$personId:';

  @override
  Future<SavedPlans?> read(String personId, String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final text =
        prefs.getString(keyFor(personId, groupId)) ??
        prefs.getString(oldKeyFor(personId));
    if (text == null) return null;
    final plans = SavedPlansJson.decode(text);
    // A copy that names someone else, or another group, is no copy of
    // theirs.
    return plans?.personId == personId && plans?.groupId == groupId
        ? plans
        : null;
  }

  @override
  Future<void> write(SavedPlans plans) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      keyFor(plans.personId, plans.groupId),
      SavedPlansJson.encode(plans),
    );
  }

  @override
  Future<void> clear(String personId, {String? groupId}) async {
    final prefs = await SharedPreferences.getInstance();
    final keys = groupId != null
        ? [keyFor(personId, groupId)]
        : [
            for (final key in prefs.getKeys())
              if (key.startsWith(_personPrefix(personId))) key,
          ];
    for (final key in keys) {
      await prefs.remove(key);
    }
    final oldText = prefs.getString(oldKeyFor(personId));
    final old = oldText == null ? null : SavedPlansJson.decode(oldText);
    if (groupId == null || old == null || old.groupId == groupId) {
      await prefs.remove(oldKeyFor(personId));
    }
  }
}
