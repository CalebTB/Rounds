import 'package:shared_preferences/shared_preferences.dart';

import 'notify_ask_store.dart';

/// Whether Allow notifications was answered, kept on the phone through
/// `shared_preferences` (Sprint 6, decision 5): iPhone's user defaults,
/// Android's shared preferences. A reinstall clears it, as it clears the
/// phone's own permission.
class PrefsNotifyAskStore implements NotifyAskStore {
  const PrefsNotifyAskStore();

  /// The one key, under the app's own preferences.
  static const askedKey = 'notify_asked';

  @override
  Future<bool> asked() async =>
      (await SharedPreferences.getInstance()).getBool(askedKey) ?? false;

  @override
  Future<void> markAsked() async {
    await (await SharedPreferences.getInstance()).setBool(askedKey, true);
  }
}
