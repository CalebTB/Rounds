import 'package:supabase_flutter/supabase_flutter.dart';

import '../nudge/nudge_failure.dart';
import 'card_waiting.dart';
import 'card_waiting_repository.dart';

/// The card row's reads and nudges through nudges-1's server functions:
/// `event_waiting(event_id)` and `nudge_all(event_id, asks)` with
/// `{answer}` alone (nudges-1 Part A, A15). Every error is read by its
/// SQLSTATE alone (`nudgeProblemForCode`), and RD016's detail for when
/// Nudge all comes back.
class SupabaseCardWaitingRepository implements CardWaitingRepository {
  SupabaseCardWaitingRepository(this._client);

  final SupabaseClient _client;

  /// The card nudges only for an answer: paying and the bring list stay on
  /// Who hasn't (chat-6 plan, Decided).
  static const _answersOnly = ['answer'];

  @override
  Future<CardWaiting> waiting(String eventId) => _call(() async {
    final answer = await _client.rpc<Object?>(
      'event_waiting',
      params: {'event_id': eventId},
    );
    return CardWaiting.fromJson(answer! as Map<String, dynamic>);
  });

  @override
  Future<DateTime?> nudgeAnswers(String eventId) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'nudge_all',
      params: {'event_id': eventId, 'asks': _answersOnly},
    );
    if (rows.isEmpty) return null;
    final back = (rows.first as Map<String, dynamic>)['back_at'];
    return back is String ? DateTime.parse(back).toUtc() : null;
  });

  /// Runs a request, and turns its error into a [NudgeFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      if (error.code == 'RD016') {
        final detail = error.details;
        throw NudgeAllTooSoon(
          detail is String ? DateTime.tryParse(detail)?.toUtc() : null,
        );
      }
      throw NudgeFailure(nudgeProblemForCode(error.code));
    } on Exception {
      throw const NudgeFailure(NudgeProblem.unreachable);
    } on TypeError {
      throw const NudgeFailure(NudgeProblem.unreachable);
    }
  }
}
