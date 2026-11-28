import 'package:supabase_flutter/supabase_flutter.dart';

import 'limits_repository.dart';
import 'name_limits.dart';

/// Reads the name limits from the `app_config` table.
class SupabaseLimitsRepository implements LimitsRepository {
  SupabaseLimitsRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'app_config';
  static const _firstNameKey = 'display_name_max_length';
  static const _groupNameKey = 'group_name_max_length';

  @override
  Future<NameLimits> nameLimits() async {
    final rows = await _client.from(_table).select('key, value').inFilter(
      'key',
      const [_firstNameKey, _groupNameKey],
    );
    final values = {for (final row in rows) row['key'] as String: row['value']};
    return NameLimits(
      firstName: _count(values, _firstNameKey),
      groupName: _count(values, _groupNameKey),
    );
  }

  static int _count(Map<String, Object?> values, String key) {
    final value = values[key];
    if (value is num) return value.toInt();
    throw StateError('app_config has no number for $key');
  }
}
