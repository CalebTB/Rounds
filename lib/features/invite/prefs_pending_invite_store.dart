import 'package:shared_preferences/shared_preferences.dart';

import 'pending_invite_store.dart';

/// The pending invite, kept on the phone through `shared_preferences`:
/// iPhone's user defaults, Android's shared preferences. One code a phone:
/// whoever signs in next on it is the one who tapped Join.
class PrefsPendingInviteStore implements PendingInviteStore {
  const PrefsPendingInviteStore();

  /// The key, under the app's own preferences.
  static const key = 'pending_invite';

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
