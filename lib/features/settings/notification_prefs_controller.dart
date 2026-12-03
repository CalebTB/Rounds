import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import 'notification_prefs.dart';
import 'settings_providers.dart';

/// The signed-in person's notification choices, as Settings shows them.
///
/// A change shows at once and saves the whole row (optimistic). When the
/// save fails the one thing changed is put back, and the failure is thrown
/// on for the screen's problem toast, whose Retry makes the same change
/// again.
class NotificationPrefsController extends AsyncNotifier<NotificationPrefs> {
  @override
  Future<NotificationPrefs> build() {
    // Read afresh for whoever is signed in.
    ref.watch(currentPersonProvider.select((person) => person?.id));
    return ref.watch(settingsRepositoryProvider).prefs();
  }

  /// Turns [which] [on] and saves it.
  Future<void> setSwitch(PrefSwitch which, bool on) => _change(
    (prefs) => prefs.withSwitch(which, on),
    undo: (prefs, before) => prefs.withSwitch(which, before.isOn(which)),
  );

  /// Picks the reminder [time], or not, and saves it.
  Future<void> setLeadTime(LeadTime time, bool on) => _change(
    (prefs) => prefs.withLeadTime(time, on),
    undo: (prefs, before) =>
        prefs.withLeadTime(time, before.leadTimes.contains(time)),
  );

  Future<void> _change(
    NotificationPrefs Function(NotificationPrefs prefs) edit, {
    required NotificationPrefs Function(
      NotificationPrefs prefs,
      NotificationPrefs before,
    )
    undo,
  }) async {
    final before = state.value;
    if (before == null) return;
    final next = edit(before);
    state = AsyncData(next);
    try {
      await ref.read(settingsRepositoryProvider).save(next);
    } catch (_) {
      // Anything changed since stays; only this goes back.
      final now = state.value;
      if (ref.mounted && now != null) state = AsyncData(undo(now, before));
      rethrow;
    }
  }
}

/// Settings' notification choices, read when Settings opens.
final notificationPrefsProvider =
    AsyncNotifierProvider.autoDispose<
      NotificationPrefsController,
      NotificationPrefs
    >(NotificationPrefsController.new);
