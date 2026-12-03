import 'package:shared_preferences/shared_preferences.dart';

import 'pay_links_ask_store.dart';

/// Whether the pay links sheet asked a person, kept on the phone through
/// `shared_preferences`: iPhone's user defaults, Android's shared
/// preferences. One key a person, so each test person signed in on one
/// phone is asked once.
class PrefsPayLinksAskStore implements PayLinksAskStore {
  const PrefsPayLinksAskStore();

  /// The key for [personId], under the app's own preferences.
  static String keyFor(String personId) => 'pay_links_asked:$personId';

  @override
  Future<bool> asked(String personId) async =>
      (await SharedPreferences.getInstance()).getBool(keyFor(personId)) ??
      false;

  @override
  Future<void> markAsked(String personId) async {
    await (await SharedPreferences.getInstance()).setBool(
      keyFor(personId),
      true,
    );
  }

  @override
  Future<void> forget(String personId) async {
    await (await SharedPreferences.getInstance()).remove(keyFor(personId));
  }
}
