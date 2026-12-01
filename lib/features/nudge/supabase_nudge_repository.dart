import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock/clock.dart';
import 'nudge_failure.dart';
import 'nudge_kind.dart';
import 'nudge_repository.dart';

/// Nudges through the server function `send_nudge`, and the ones sent read
/// from `nudges`, whose access rules give the caller only the rows they
/// sent, while they are an active member of the event's group.
///
/// "Lately" is the server's 24 hours, counted back from [_clock]'s now.
/// Every request's error is read by its SQLSTATE alone
/// (`nudgeProblemForCode`).
class SupabaseNudgeRepository implements NudgeRepository {
  SupabaseNudgeRepository(this._client, this._clock);

  final SupabaseClient _client;
  final Clock _clock;

  static const _nudges = 'nudges';

  /// The server's rule: one nudge per person, kind and event in this long.
  static const window = Duration(hours: 24);

  @override
  Future<void> send(String eventId, String personId, NudgeKind kind) => _call(
    () => _client.rpc<void>(
      'send_nudge',
      params: {
        'nudge_event_id': eventId,
        'nudge_to': personId,
        'nudge_kind': kind.wire,
      },
    ),
  );

  @override
  Future<Set<String>> nudgedRecently(String eventId, NudgeKind kind) =>
      _call(() async {
        final since = _clock.now().subtract(window).toUtc();
        final rows = await _client
            .from(_nudges)
            .select('to_user')
            .eq('event_id', eventId)
            .eq('kind', kind.wire)
            .gt('sent_at', since.toIso8601String());
        return {for (final row in rows) row['to_user'] as String};
      });

  /// Runs a request, and turns its error into a [NudgeFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw NudgeFailure(nudgeProblemForCode(error.code));
    } on Exception {
      throw const NudgeFailure(NudgeProblem.unreachable);
    }
  }
}
