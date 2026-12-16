import 'package:shared_preferences/shared_preferences.dart';

import 'whats_new_seen_store.dart';

/// [WhatsNewSeenStore] through `shared_preferences`, next to the first
/// open's `launch_seen`: iPhone's user defaults, Android's shared
/// preferences. A reinstall clears it.
class PrefsWhatsNewSeenStore implements WhatsNewSeenStore {
  const PrefsWhatsNewSeenStore();

  /// The one key, under the app's own preferences (Decided 4).
  static const seenKey = 'whats_new_seen';

  @override
  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(seenKey);
  }

  @override
  Future<void> write(String version) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(seenKey, version);
  }
}
