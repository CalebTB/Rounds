import 'package:supabase_flutter/supabase_flutter.dart';

import '../events/events_failure.dart';
import 'poll_draft.dart';
import 'polls_repository.dart';

/// Date polls through the server functions `create_poll`, `vote_on_poll`
/// and `pick_poll_day` (Sprint 7). The phone writes no poll table itself.
///
/// Every request's error is read by its SQLSTATE alone
/// (`eventsProblemForCode`), as `SupabaseEventsRepository` reads them.
class SupabasePollsRepository implements PollsRepository {
  SupabasePollsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<String> createPoll(
    PollDraft draft, {
    required String groupId,
    required String zoneName,
    required String eventId,
  }) {
    final time = draft.time;
    return _call(
      () => _client.rpc<String>(
        'create_poll',
        // All nine keys, nulls too: with fewer, Sprint 16's overload and
        // v1's group-less one can't be told apart.
        params: {
          'target_group_id': groupId,
          'poll_event_id': eventId,
          'poll_title': draft.title,
          'poll_days': [for (final day in draft.days) day.isoDate],
          'poll_time': time == null ? null : _wireTime(time.hour, time.minute),
          'poll_time_zone': zoneName,
          'poll_place_name': draft.placeName,
          'poll_address': draft.address,
          'poll_note': draft.note,
        },
      ),
    );
  }

  @override
  Future<void> vote(String optionId, {required bool available}) => _call(
    () => _client.rpc<void>(
      'vote_on_poll',
      params: {'vote_option_id': optionId, 'vote_available': available},
    ),
  );

  @override
  Future<void> pick(String eventId, String optionId) => _call(
    () => _client.rpc<void>(
      'pick_poll_day',
      params: {'pick_event_id': eventId, 'pick_option_id': optionId},
    ),
  );

  /// A Postgres `time`: `HH:MM:00`.
  static String _wireTime(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}:00';

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on PostgrestException catch (error) {
      throw EventsFailure(eventsProblemForCode(error.code));
    } on Exception {
      throw const EventsFailure(EventsProblem.unreachable);
    }
  }
}
