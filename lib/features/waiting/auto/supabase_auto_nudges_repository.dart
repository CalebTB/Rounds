import 'package:supabase_flutter/supabase_flutter.dart';

import 'auto_nudges.dart';
import 'auto_nudges_repository.dart';

/// [AutoNudgesRepository] on the event's `auto_nudge_*` columns, which
/// anyone who sees the event can read, and the server function
/// `set_auto_nudges`, the only way to change them (nudges-1 Part A).
class SupabaseAutoNudgesRepository implements AutoNudgesRepository {
  SupabaseAutoNudgesRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<AutoNudges> read(String eventId) async {
    final row = await _client
        .from('events')
        .select(
          'auto_nudge_answers, auto_nudge_payments, auto_nudge_bring, '
          'auto_nudge_every_days',
        )
        .eq('id', eventId)
        .single();
    return AutoNudges(
      answers: row['auto_nudge_answers'] as bool,
      payments: row['auto_nudge_payments'] as bool,
      bring: row['auto_nudge_bring'] as bool,
      pace: AutoNudgePace.ofDays((row['auto_nudge_every_days'] as num).toInt()),
    );
  }

  @override
  Future<void> save(String eventId, AutoNudges nudges) => _client.rpc<void>(
    'set_auto_nudges',
    params: {
      'event_id': eventId,
      'answers': nudges.answers,
      'payments': nudges.payments,
      'bring': nudges.bring,
      'every_days': nudges.pace.days,
    },
  );
}
