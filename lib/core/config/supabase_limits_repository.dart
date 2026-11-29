import 'package:supabase_flutter/supabase_flutter.dart';

import 'event_limits.dart';
import 'limits_repository.dart';
import 'name_limits.dart';

/// Reads the limits from the `app_config` table.
class SupabaseLimitsRepository implements LimitsRepository {
  SupabaseLimitsRepository(this._client);

  final SupabaseClient _client;

  static const _table = 'app_config';
  static const _firstNameKey = 'display_name_max_length';
  static const _groupNameKey = 'group_name_max_length';
  static const _eventTitleKey = 'event_title_max_length';
  static const _placeNameKey = 'place_name_max_length';
  static const _addressKey = 'address_max_length';
  static const _eventNoteKey = 'event_note_max_length';

  @override
  Future<NameLimits> nameLimits() async {
    final values = await _read(const [_firstNameKey, _groupNameKey]);
    return NameLimits(
      firstName: _count(values, _firstNameKey),
      groupName: _count(values, _groupNameKey),
    );
  }

  @override
  Future<EventLimits> eventLimits() async {
    final values = await _read(const [
      _eventTitleKey,
      _placeNameKey,
      _addressKey,
      _eventNoteKey,
    ]);
    return EventLimits(
      title: _count(values, _eventTitleKey),
      placeName: _count(values, _placeNameKey),
      address: _count(values, _addressKey),
      note: _count(values, _eventNoteKey),
    );
  }

  /// The values of [keys], by key.
  Future<Map<String, Object?>> _read(List<String> keys) async {
    final rows = await _client
        .from(_table)
        .select('key, value')
        .inFilter('key', keys);
    return {for (final row in rows) row['key'] as String: row['value']};
  }

  static int _count(Map<String, Object?> values, String key) {
    final value = values[key];
    if (value is num) return value.toInt();
    throw StateError('app_config has no number for $key');
  }
}
