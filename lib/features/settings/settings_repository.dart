import 'notification_prefs.dart';

/// The signed-in person's notification choices on the server. Only this
/// knows where they live. Each call throws a `SettingsFailure` when it
/// doesn't go through.
abstract interface class SettingsRepository {
  /// What they want pushed, everything on until they change it.
  Future<NotificationPrefs> prefs();

  /// Saves the whole row as [prefs] has it. Changing the reminder times
  /// rebuilds their reminders on the server.
  Future<void> save(NotificationPrefs prefs);
}
