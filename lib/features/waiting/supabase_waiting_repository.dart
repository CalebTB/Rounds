import 'package:supabase_flutter/supabase_flutter.dart';

import 'event_waiting.dart';
import 'waiting_ask.dart';
import 'waiting_failure.dart';
import 'waiting_repository.dart';

/// Who hasn't through the server functions `event_waiting` and
/// `nudge_all`, which check the caller is the event's host themselves.
/// Every request's error is read by its SQLSTATE alone
/// (`WaitingFailure.fromServer`).
class SupabaseWaitingRepository implements WaitingRepository {
  SupabaseWaitingRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<EventWaiting> read(String eventId) => _call(() async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'event_waiting',
      params: {'event_id': eventId},
    );
    return EventWaiting.fromJson(json);
  });

  @override
  Future<NudgeAllSent> nudgeAll(String eventId, {Set<WaitingAsk>? asks}) =>
      _call(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'nudge_all',
          params: {
            'event_id': eventId,
            if (asks != null) 'asks': [for (final ask in asks) ask.wire],
          },
        );
        final row = rows.single as Map<String, dynamic>;
        final back = row['back_at'];
        return (
          nudged: (row['nudged'] as num).toInt(),
          backAt: back is String ? DateTime.parse(back).toUtc() : null,
        );
      });

  /// Runs a request, and turns its error into a [WaitingFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw WaitingFailure.fromServer(error.code, error.details?.toString());
    } on TypeError {
      // An answer of the wrong shape.
      throw const WaitingFailure(WaitingProblem.unreachable);
    } on StateError {
      // Nudge all answered with no row, or more than one.
      throw const WaitingFailure(WaitingProblem.unreachable);
    } on Exception {
      // No answer, or one that can't be read.
      throw const WaitingFailure(WaitingProblem.unreachable);
    }
  }
}
