import 'package:supabase_flutter/supabase_flutter.dart';

import '../events/event.dart';
import 'recent_place.dart';
import 'recent_places_repository.dart';

/// The places in `events`: each event's `place_name` and `address`, read
/// with when it was made. No table of their own (places-1, Decided 2).
///
/// Row-level security hides an event from anyone outside its group, and a
/// circle's event from anyone outside the circle, so only places the
/// caller can already see on an event come back.
class SupabaseRecentPlacesRepository implements RecentPlacesRepository {
  const SupabaseRecentPlacesRepository(this._client);

  final SupabaseClient _client;

  static const _events = 'events';

  @override
  Future<List<RecentPlace>> used(String groupId, {required int limit}) async {
    try {
      final rows = await _client
          .from(_events)
          .select('place_name, address, created_at')
          .eq('group_id', groupId)
          .neq('status', EventStatus.cancelled.wireName)
          .or('place_name.not.is.null,address.not.is.null')
          .order('created_at', ascending: false)
          .order('id', ascending: true)
          .limit(limit);
      return [
        for (final row in rows)
          RecentPlace(
            name: row['place_name'] as String?,
            address: row['address'] as String?,
            usedAt: DateTime.parse(row['created_at'] as String),
          ),
      ];
    } on Exception {
      throw const PlacesFailure();
    }
  }
}
