import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'secure_values.dart';

/// Where Supabase keeps the signed-in session between runs: the phone's
/// Keychain or Keystore ([SecureValues]), not its preferences (Sprint 14.5).
///
/// [initialize] runs once, before Supabase recovers the session:
/// 1. With no first-run flag in the preferences, which a reinstall wipes
///    while the Keychain outlives deleting the app, any session left in
///    secure storage is deleted, so a reinstall starts signed out.
/// 2. A session an earlier build kept in the preferences, under
///    `supabase_flutter`'s own key, is carried into secure storage (unless
///    it already holds one) and removed from the preferences, so updating
///    keeps you signed in and leaves no session there.
/// 3. The flag is set.
class SecureSessionStorage extends LocalStorage {
  SecureSessionStorage({required String supabaseUrl, required this.values})
    : sessionKey = sessionKeyFor(supabaseUrl);

  /// The phone's protected storage.
  final SecureValues values;

  /// The key the session is kept under, here and in the old preferences.
  final String sessionKey;

  /// The first-run flag, in the app's own preferences.
  static const firstRunKey = 'session_store_ready';

  /// The key `supabase_flutter`'s `SharedPreferencesLocalStorage` keeps the
  /// session under for the project at [supabaseUrl], as `Supabase.initialize`
  /// derives it: `sb-<first part of the host>-auth-token`.
  static String sessionKeyFor(String supabaseUrl) =>
      'sb-${Uri.parse(supabaseUrl).host.split('.').first}-auth-token';

  @override
  Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool(firstRunKey) ?? false)) {
        await values.delete(sessionKey);
      }
      final old = prefs.getString(sessionKey);
      if (old != null) {
        if (await values.read(sessionKey) == null) {
          await values.write(sessionKey, old);
        }
        await prefs.remove(sessionKey);
      }
      await prefs.setBool(firstRunKey, true);
    } on Object catch (error) {
      // Left part done: the flag stays unset and an old session stays in
      // the preferences until it is safely carried over, so the next start
      // tries again.
      debugPrint('The session store did not get ready: $error');
    }
  }

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;

  @override
  Future<String?> accessToken() async {
    try {
      return await values.read(sessionKey);
    } on Object catch (error) {
      debugPrint('The kept session could not be read: $error');
      return null;
    }
  }

  @override
  Future<void> removePersistedSession() => values.delete(sessionKey);

  @override
  Future<void> persistSession(String persistSessionString) =>
      values.write(sessionKey, persistSessionString);
}
