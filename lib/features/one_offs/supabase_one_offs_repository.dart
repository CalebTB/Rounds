import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock/calendar_day.dart';
import '../events/rsvp_response.dart';
import 'event_person.dart';
import 'one_off.dart';
import 'one_offs_failure.dart';
import 'one_offs_repository.dart';

/// [OneOffsRepository] on the server functions `my_one_offs`, `event_link`,
/// `replace_event_link`, `set_event_muted`, `leave_event`, `event_people`,
/// `remove_guest`, `claim_guest` and `make_round`, and the `event_links`
/// table, which only an event's host reads. Every error is read by its
/// SQLSTATE alone.
class SupabaseOneOffsRepository implements OneOffsRepository {
  SupabaseOneOffsRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<OneOff>> myOneOffs() => _call(() async {
    final rows = await _client.rpc<List<dynamic>>('my_one_offs');
    return [for (final row in rows) _oneOff(row as Map<String, dynamic>)];
  });

  @override
  Future<String> eventLink(String eventId) => _call(
    () => _client.rpc<String>('event_link', params: {'event_id': eventId}),
  );

  @override
  Future<String> replaceEventLink(String eventId) => _call(
    () => _client.rpc<String>(
      'replace_event_link',
      params: {'event_id': eventId},
    ),
  );

  @override
  Future<void> setMuted(String eventId, bool muted) => _call(
    () => _client.rpc<void>(
      'set_event_muted',
      params: {'event_id': eventId, 'muted': muted},
    ),
  );

  @override
  Future<void> leave(String eventId) => _call(
    () => _client.rpc<void>('leave_event', params: {'event_id': eventId}),
  );

  @override
  Future<List<EventPerson>> eventPeople(String eventId) => _call(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'event_people',
      params: {'event_id': eventId},
    );
    return [for (final row in rows) _person(row as Map<String, dynamic>)];
  });

  @override
  Future<void> removeGuest(String guestId) => _call(
    () => _client.rpc<void>('remove_guest', params: {'guest_id': guestId}),
  );

  @override
  Future<String> claimGuest({required String code, required String token}) =>
      _call(
        () => _client.rpc<String>(
          'claim_guest',
          params: {'link_code': code, 'guest_token': token},
        ),
      );

  @override
  Future<String?> eventOfLink(String code) => _call(() async {
    final row = await _client
        .from('event_links')
        .select('event_id')
        .eq('code', code)
        .isFilter('ended_at', null)
        .maybeSingle();
    return row?['event_id'] as String?;
  });

  @override
  Future<String> makeRound({
    required String eventId,
    required String groupName,
  }) => _call(
    () => _client.rpc<String>(
      'make_round',
      params: {'event_id': eventId, 'group_name': groupName},
    ),
  );

  static OneOff _oneOff(Map<String, dynamic> row) => OneOff(
    eventId: row['event_id'] as String,
    title: row['title'] as String,
    startsAt: _moment(row['starts_at']),
    startsOn: switch (row['starts_on']) {
      final String day => CalendarDay.parse(day),
      _ => null,
    },
    timeZone: row['time_zone'] as String?,
    endsAt: _moment(row['ends_at']),
    cancelled: row['status'] == 'cancelled',
    muted: row['muted'] as bool? ?? false,
    isHost: row['is_host'] as bool? ?? false,
    hostName: row['host_name'] as String?,
  );

  static EventPerson _person(Map<String, dynamic> row) => EventPerson(
    kind: row['kind'] == 'guest'
        ? EventPersonKind.guest
        : EventPersonKind.member,
    userId: row['user_id'] as String?,
    guestId: row['guest_id'] as String?,
    displayName: row['display_name'] as String? ?? '',
    avatarPath: row['avatar_path'] as String?,
    answer: switch (row['answer']) {
      final String answer => RsvpResponse.fromWire(answer),
      _ => null,
    },
    plusOnes: (row['plus_ones'] as num?)?.toInt() ?? 0,
    answeredByLink: row['answered_by_link'] as bool? ?? false,
    isHost: row['is_host'] as bool? ?? false,
    venmo: row['venmo'] as String?,
    cashapp: row['cashapp'] as String?,
    zelle: row['zelle'] as String?,
    invitedAt: _moment(row['invited_at']),
  );

  static DateTime? _moment(Object? value) =>
      value is String ? DateTime.parse(value) : null;

  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on OneOffsFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw OneOffsFailure(oneOffsProblemForCode(error.code));
    } on Exception {
      throw const OneOffsFailure(OneOffsProblem.unreachable);
    }
  }
}
