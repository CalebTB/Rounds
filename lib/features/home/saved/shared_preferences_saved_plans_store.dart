import 'package:shared_preferences/shared_preferences.dart';

import 'saved_plans.dart';
import 'saved_plans_json.dart';
import 'saved_plans_store.dart';

/// [SavedPlansStore] in `shared_preferences`, as chat's saved copies are:
/// one JSON value per person, under `home_plans:<person id>`. A reinstall
/// clears them.
class SharedPreferencesSavedPlansStore implements SavedPlansStore {
  const SharedPreferencesSavedPlansStore();

  /// The key of [personId]'s saved plans.
  static String keyFor(String personId) => '$_prefix$personId';

  static const _prefix = 'home_plans:';

  @override
  Future<SavedPlans?> read(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    final text = prefs.getString(keyFor(personId));
    if (text == null) return null;
    final plans = SavedPlansJson.decode(text);
    // A copy that names someone else is no copy of theirs.
    return plans?.personId == personId ? plans : null;
  }

  @override
  Future<void> write(SavedPlans plans) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyFor(plans.personId), SavedPlansJson.encode(plans));
  }

  @override
  Future<void> clear(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyFor(personId));
  }
}
