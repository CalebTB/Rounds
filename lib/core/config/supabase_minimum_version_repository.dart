import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../launch/app_version.dart';
import 'minimum_version_repository.dart';

/// Reads the minimum version from the `app_config` table: its value is a
/// JSON string such as `"1.0.0"`, one key for each phone.
class SupabaseMinimumVersionRepository implements MinimumVersionRepository {
  SupabaseMinimumVersionRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'app_config';
  static const _iosKey = 'min_app_version_ios';
  static const _androidKey = 'min_app_version_android';

  @override
  Future<AppVersion?> minimumFor(TargetPlatform platform) async {
    final key = switch (platform) {
      TargetPlatform.iOS => _iosKey,
      TargetPlatform.android => _androidKey,
      _ => null,
    };
    if (key == null) return null;
    final row = await _client
        .from(_table)
        .select('value')
        .eq('key', key)
        .maybeSingle();
    final value = row?['value'];
    return value is String ? AppVersion.tryParse(value) : null;
  }
}
