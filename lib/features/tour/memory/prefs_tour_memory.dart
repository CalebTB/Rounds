import 'package:shared_preferences/shared_preferences.dart';

import '../tour_memory.dart';

/// Where the tour's offer stands for each person, kept on the phone
/// through `shared_preferences`: iPhone's user defaults, Android's shared
/// preferences (tour-1, Builds 1 and Decided 4). One key a person,
/// `tour_offer.<personId>`, holding `due` or `done`; nothing stored is
/// [TourOfferState.none]. No server table, so a reinstall or a new phone
/// starts afresh, and someone already in a group is never owed it there.
class PrefsTourMemory implements TourMemory {
  const PrefsTourMemory();

  /// The key for [personId], under the app's own preferences.
  static String keyFor(String personId) => 'tour_offer.$personId';

  @override
  Future<TourOfferState> state(String personId) async {
    final stored = (await SharedPreferences.getInstance()).getString(
      keyFor(personId),
    );
    return switch (stored) {
      'due' => TourOfferState.due,
      'done' => TourOfferState.done,
      _ => TourOfferState.none,
    };
  }

  @override
  Future<void> markDue(String personId) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(keyFor(personId))) return;
    await prefs.setString(keyFor(personId), 'due');
  }

  @override
  Future<void> markDone(String personId) async {
    await (await SharedPreferences.getInstance()).setString(
      keyFor(personId),
      'done',
    );
  }

  @override
  Future<void> forget(String personId) async {
    await (await SharedPreferences.getInstance()).remove(keyFor(personId));
  }
}
