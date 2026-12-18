import 'package:shared_preferences/shared_preferences.dart';

import 'envelope_memory.dart';

/// Which envelopes each person has seen, kept on the phone through
/// `shared_preferences`: iPhone's user defaults, Android's shared
/// preferences (bday-1, Decided 14). One key a person,
/// `birthday_envelopes.<personId>`, holding the plans' ids. A plan is one
/// person's birthday in one group in one year, so the list grows by a few
/// ids a year at most.
class PrefsEnvelopeMemory implements EnvelopeMemory {
  const PrefsEnvelopeMemory();

  /// The key for [personId], under the app's own preferences.
  static String keyFor(String personId) => 'birthday_envelopes.$personId';

  @override
  Future<Set<String>> shown(String personId) async =>
      ((await SharedPreferences.getInstance()).getStringList(
                keyFor(personId),
              ) ??
              const <String>[])
          .toSet();

  @override
  Future<void> remember(String personId, String planId) async {
    final prefs = await SharedPreferences.getInstance();
    final shown = prefs.getStringList(keyFor(personId)) ?? const <String>[];
    if (shown.contains(planId)) return;
    await prefs.setStringList(keyFor(personId), [...shown, planId]);
  }
}
