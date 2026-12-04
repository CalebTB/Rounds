import 'package:shared_preferences/shared_preferences.dart';

import 'pending_invite_store.dart';

/// The seen invite, kept through `shared_preferences` beside the pending
/// one, under its own key. It keeps a code the same way, so it shares the
/// pending invite's store interface.
class PrefsSeenInviteStore implements PendingInviteStore {
  const PrefsSeenInviteStore();

  /// The key, under the app's own preferences.
  static const key = 'seen_invite';

  @override
  Future<String?> read() async =>
      (await SharedPreferences.getInstance()).getString(key);

  @override
  Future<void> write(String code) async {
    await (await SharedPreferences.getInstance()).setString(key, code);
  }

  @override
  Future<void> clear() async {
    await (await SharedPreferences.getInstance()).remove(key);
  }
}
