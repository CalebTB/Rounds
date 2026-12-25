import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../chat/chat_message.dart';
import '../events/event_draft.dart';
import '../events/event_fields.dart';
import '../events/events_failure.dart';
import 'headcount.dart';
import 'headcount_failure.dart';
import 'headcount_repository.dart';
import 'supabase_headcount_changes.dart';

/// The headcounts in `headcounts` and their answers in
/// `headcount_answers`, read under their select policies, and the server
/// functions `ask_headcount`, `answer_headcount`, `close_headcount` and
/// `headcount_to_event` (Chat piece 2, Part A).
///
/// Reads are lists of at most one row, never `.maybeSingle()`, so an
/// error keeps its own code.
class SupabaseHeadcountRepository implements HeadcountRepository {
  SupabaseHeadcountRepository(this._client)
    : _changes = SupabaseHeadcountChanges(_client);

  final SupabaseClient _client;
  final SupabaseHeadcountChanges _changes;

  static const _headcounts = 'headcounts';
  static const _answers = 'headcount_answers';

  @override
  Future<ChatMessage> ask({
    required String groupId,
    required String clientId,
    required String question,
    CalendarDay? day,
  }) => _call(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'ask_headcount',
      params: {
        'group_id': groupId,
        'client_id': clientId,
        'question': question,
        'day': day?.isoDate,
      },
    );
    return ChatMessage.fromRow(row);
  });

  @override
  Future<Headcount> headcount(String headcountId) => _call(() async {
    final rows = await _client
        .from(_headcounts)
        .select(
          'id, message_id, group_id, asker_id, question, day, closed_at, '
          'event_id',
        )
        .eq('id', headcountId)
        .limit(1);
    if (rows.isEmpty) {
      throw const HeadcountFailure(HeadcountProblem.notFound);
    }
    final answers = await _client
        .from(_answers)
        .select('user_id, answer')
        .eq('headcount_id', headcountId)
        .order('updated_at', ascending: true)
        .order('id', ascending: true);
    return Headcount.fromRows(rows.single, answers);
  });

  @override
  Future<void> answer(String headcountId, HeadcountAnswer? answer) => _call(
    () => _client.rpc<void>(
      'answer_headcount',
      params: {'headcount_id': headcountId, 'answer': answer?.wireName},
    ),
  );

  @override
  Future<void> close(String headcountId) => _call(
    () => _client.rpc<void>(
      'close_headcount',
      params: {'headcount_id': headcountId},
    ),
  );

  @override
  Future<String> toEvent(
    String headcountId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
    required String eventId,
    String? circleId,
    bool guestsOn = false,
  }) async {
    try {
      return await _client.rpc<String>(
        'headcount_to_event',
        params: {
          'headcount_id': headcountId,
          ...eventFields(draft, zone, zoneName),
          'new_event_id': eventId,
          'event_circle_id': circleId,
          'event_guests_on': guestsOn,
        },
      );
    } on PostgrestException catch (error) {
      throw EventsFailure(eventsProblemForCode(error.code));
    } on Exception {
      throw const EventsFailure(EventsProblem.unreachable);
    }
  }

  @override
  Stream<void> changes(String groupId) => _changes.forGroup(groupId);

  /// Runs a request, and turns its error into a [HeadcountFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on HeadcountFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw HeadcountFailure(headcountProblemForCode(error.code));
    } on Exception {
      throw const HeadcountFailure(HeadcountProblem.unreachable);
    } on TypeError {
      throw const HeadcountFailure(HeadcountProblem.unreachable);
    }
  }
}
