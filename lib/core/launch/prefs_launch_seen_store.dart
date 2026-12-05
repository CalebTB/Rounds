import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'launch_seen_store.dart';

/// Whether the first open has happened, kept on the phone through
/// `shared_preferences`: iPhone's user defaults, Android's shared
/// preferences. A reinstall clears it.
class PrefsLaunchSeenStore implements LaunchSeenStore {
  const PrefsLaunchSeenStore();

  /// The one key, under the app's own preferences.
  static const seenKey = 'launch_seen';

  @override
  Future<bool> takeFirstOpen() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(seenKey) ?? false) return false;
      await prefs.setBool(seenKey, true);
      return true;
    } on Object catch (error) {
      debugPrint('The first open is unknown: $error');
      return false;
    }
  }
}
