import 'package:supabase_flutter/supabase_flutter.dart';

import 'notification_prefs.dart';
import 'settings_call.dart';
import 'settings_repository.dart';

/// Notification choices on Supabase, through Sprint 11's server functions:
/// `my_notification_prefs` answers a one-row list, everything on until the
/// person changes it; `set_notification_prefs` writes the whole row.
class SupabaseSettingsRepository implements SettingsRepository {
  SupabaseSettingsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<NotificationPrefs> prefs() => settingsCall(() async {
    final rows = await _client.rpc<List<dynamic>>('my_notification_prefs');
    return NotificationPrefs.fromJson(
      (rows.single as Map).cast<String, dynamic>(),
    );
  });

  @override
  Future<void> save(NotificationPrefs prefs) => settingsCall(
    () => _client.rpc<void>('set_notification_prefs', params: prefs.toJson()),
  );
}
