import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../poll/poll_detail.dart';
import '../poll/poll_option.dart';
import 'event.dart';
import 'event_detail.dart';
import 'event_draft.dart';
import 'event_repeat.dart';
import 'event_start.dart';
import 'events_failure.dart';
import 'events_repository.dart';
import 'rsvp_response.dart';
import 'supabase_answer_changes.dart';

/// The events in `events` (the Bring list switch is its `bring_list_on`),
/// their answers in `rsvps` and the Secret Santa switch in `secret_santa`,
/// and the server functions `create_event` and
/// `update_event`, which save an event and its Secret Santa row together
/// (decision 15), and `cancel_event`. Answers are heard live through
/// Realtime (`SupabaseAnswerChanges`).
///
/// Every read names its columns (Sprint 1's lesson from `profiles`), and
/// an event is read with its answers and its Secret Santa row embedded, in
/// one request.
///
/// Every request's error is read by its SQLSTATE alone
/// (`eventsProblemForCode`), so a problem means the same in every method.
/// Nothing reads with `.maybeSingle()`: postgrest-dart replaces an error
/// on such a read with one whose code is the HTTP status (`401`, `403`)
/// and whose message is the server's whole answer, so its SQLSTATE is lost.
class SupabaseEventsRepository implements EventsRepository {
  SupabaseEventsRepository(this._client)
    : _changes = SupabaseAnswerChanges(_client);

  final SupabaseClient _client;
  final SupabaseAnswerChanges _changes;

  static const _events = 'events';
  static const _rsvps = 'rsvps';

  static const _eventColumns =
      'id, group_id, circle_id, creator_id, title, note, starts_at, starts_on, '
      'place_name, address, created_at, status, cancelled_at, ends_at, '
      'time_zone, repeat_unit, repeat_every, series_id, bring_list_on, '
      'guests_on, '
      'rsvps(user_id, response, plus_ones, updated_at), '
      'secret_santa(event_id), '
      'date_poll_options(id, starts_at, starts_on, '
      'date_poll_votes(user_id, available, updated_at))';

  /// Not over yet: `ends_at` after [now] (decision 8), or a date poll
  /// still open, which has no day (Sprint 7, decision 2). A poll cancelled
  /// before its day was picked has neither, and is in no list.
  @override
  Future<List<EventDetail>> upcoming(String groupId, DateTime now) =>
      _call(() async {
        final rows = await _client
            .from(_events)
            .select(_eventColumns)
            .eq('group_id', groupId)
            .or(
              'ends_at.gt.${now.toUtc().toIso8601String()},'
              'status.eq.${EventStatus.polling.wireName}',
            );
        return [for (final row in rows) _detail(row)];
      });

  /// Over: `ends_at` at or before [now] (decision 8), the latest ended
  /// first, at most [limit].
  @override
  Future<List<EventDetail>> past(
    String groupId,
    DateTime now, {
    required int limit,
  }) => _call(() async {
    final rows = await _client
        .from(_events)
        .select(_eventColumns)
        .eq('group_id', groupId)
        .lte('ends_at', now.toUtc().toIso8601String())
        .order('ends_at', ascending: false)
        .order('id', ascending: true)
        .limit(limit);
    return [for (final row in rows) _detail(row)];
  });

  @override
  Future<bool> hasAnyEvent(String groupId) => _call(() async {
    final rows = await _client
        .from(_events)
        .select('id')
        .eq('group_id', groupId)
        .limit(1);
    return rows.isNotEmpty;
  });

  @override
  Future<EventDetail> event(String eventId) => _call(() async {
    // Row-level security hides an event from anyone outside its group, so
    // no row is what they get. Read as a list of at most one, so an error
    // keeps its own code (see the class's note on `.maybeSingle()`).
    final rows = await _client
        .from(_events)
        .select(_eventColumns)
        .eq('id', eventId)
        .limit(1);
    if (rows.isEmpty) throw const EventsFailure(EventsProblem.notFound);
    return _detail(rows.single);
  });

  @override
  Future<String> create(
    String? groupId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
    required String eventId,
    String? circleId,
    bool guestsOn = false,
  }) => _call(
    () => _client.rpc<String>(
      'create_event',
      params: {
        'event_group_id': groupId,
        ..._fields(draft, zone, zoneName),
        'new_event_id': eventId,
        'event_circle_id': circleId,
        'event_guests_on': guestsOn,
      },
    ),
  );

  @override
  Future<void> update(
    String eventId,
    EventDraft draft, {
    required PhoneTimeZone zone,
    String? zoneName,
  }) => _call(
    () => _client.rpc<void>(
      'update_event',
      params: {'target_event_id': eventId, ..._fields(draft, zone, zoneName)},
    ),
  );

  @override
  Future<void> cancel(String eventId) => _call(
    () =>
        _client.rpc<void>('cancel_event', params: {'target_event_id': eventId}),
  );

  /// One row per person and event: a first answer inserts it, a changed
  /// one updates it, with the guests in the same write when given; an
  /// upsert changes only the columns it sends, so no guests keeps theirs.
  /// The server sets `updated_at`, and the guests to 0 for any answer but
  /// going.
  @override
  Future<void> answer(
    String eventId, {
    required String personId,
    required RsvpResponse response,
    int? guests,
  }) => _call(() async {
    await _client.from(_rsvps).upsert({
      'event_id': eventId,
      'user_id': personId,
      'response': response.wireName,
      'plus_ones': ?guests,
    }, onConflict: 'event_id,user_id');
  });

  @override
  Stream<void> answerChanges(String eventId) => _changes.forEvent(eventId);

  @override
  Stream<void> groupAnswerChanges(String groupId) => _changes.forGroup(groupId);

  /// Every field both server functions take, all of them each time: an
  /// update replaces every field, so a cleared time or place is sent as
  /// null, and the repeat is always sent, both null for Never.
  static Map<String, Object?> _fields(
    EventDraft draft,
    PhoneTimeZone zone,
    String? zoneName,
  ) {
    final start = draft.startIn(zone);
    final repeat = draft.repeat;
    return {
      'event_title': draft.title,
      'event_starts_at': switch (start) {
        StartsAt(:final moment) => moment.toIso8601String(),
        StartsOn() => null,
      },
      'event_starts_on': switch (start) {
        StartsOn(:final day) => day.isoDate,
        StartsAt() => null,
      },
      'event_place_name': draft.placeName,
      'event_address': draft.address,
      'event_note': draft.note,
      'secret_santa_on': draft.secretSanta,
      'bring_list_on': draft.bringList,
      'event_time_zone': zoneName,
      'event_repeat_unit': repeat?.unit.wireName,
      'event_repeat_every': repeat?.every,
    };
  }

  static EventDetail _detail(Map<String, dynamic> row) {
    final answers = [
      for (final answer in row['rsvps'] as List<dynamic>)
        answer as Map<String, dynamic>,
    ]..sort(_byWhenAnswered);
    return EventDetail(
      event: _event(row),
      answers: {
        for (final answer in answers)
          answer['user_id'] as String: RsvpResponse.fromWire(
            answer['response'] as String,
          ),
      },
      guests: {
        for (final answer in answers)
          if (((answer['plus_ones'] as num?) ?? 0) > 0)
            answer['user_id'] as String: (answer['plus_ones'] as num).toInt(),
      },
      poll: _poll(row['date_poll_options']),
    );
  }

  /// A date poll's days, earliest first, and everyone's votes; null for an
  /// event that was never a poll.
  static PollDetail? _poll(Object? embedded) {
    final rows = [
      for (final option in (embedded as List<dynamic>?) ?? const [])
        option as Map<String, dynamic>,
    ];
    if (rows.isEmpty) return null;
    final options = [
      for (final row in rows)
        PollOption(
          id: row['id'] as String,
          start:
              _start(row) ??
              (throw const FormatException('A poll day with no start')),
        ),
    ]..sort((a, b) => _startOrder(a.start, b.start));
    final votes = <String, Map<String, bool>>{};
    final votedAt = <String, DateTime>{};
    for (final row in rows) {
      final day = votes[row['id'] as String] = {};
      for (final vote in row['date_poll_votes'] as List<dynamic>) {
        final each = vote as Map<String, dynamic>;
        final person = each['user_id'] as String;
        day[person] = each['available'] as bool;
        final at = DateTime.parse(each['updated_at'] as String);
        final last = votedAt[person];
        if (last == null || at.isAfter(last)) votedAt[person] = at;
      }
    }
    return PollDetail(options: options, votes: votes, votedAt: votedAt);
  }

  /// Earliest first. A poll's days are all moments or all dates.
  static int _startOrder(EventStart a, EventStart b) => switch ((a, b)) {
    (StartsAt(moment: final x), StartsAt(moment: final y)) => x.compareTo(y),
    (StartsOn(day: final x), StartsOn(day: final y)) => x.compareTo(y),
    (StartsOn(), StartsAt()) => -1,
    (StartsAt(), StartsOn()) => 1,
  };

  /// Earliest answer first; two at the same moment by the person's id.
  static int _byWhenAnswered(Map<String, dynamic> a, Map<String, dynamic> b) {
    final byTime = DateTime.parse(
      a['updated_at'] as String,
    ).compareTo(DateTime.parse(b['updated_at'] as String));
    return byTime != 0
        ? byTime
        : (a['user_id'] as String).compareTo(b['user_id'] as String);
  }

  static Event _event(Map<String, dynamic> row) => Event(
    id: row['id'] as String,
    groupId: row['group_id'] as String?,
    circleId: row['circle_id'] as String?,
    guestsOn: row['guests_on'] as bool? ?? false,
    creatorId: row['creator_id'] as String,
    title: row['title'] as String,
    note: row['note'] as String?,
    start: _start(row),
    placeName: row['place_name'] as String?,
    address: row['address'] as String?,
    secretSanta: _hasRow(row['secret_santa']),
    bringListOn: row['bring_list_on'] as bool? ?? false,
    createdAt: DateTime.parse(row['created_at'] as String),
    endsAt: switch (row['ends_at']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
    status: EventStatus.fromWire(row['status'] as String),
    cancelledAt: switch (row['cancelled_at']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
    repeat: EventRepeat.fromWire(
      row['repeat_unit'] as String?,
      (row['repeat_every'] as num?)?.toInt(),
    ),
    timeZone: row['time_zone'] as String?,
    seriesId: row['series_id'] as String?,
  );

  /// The start a row stores, or null for an event with no day: a date
  /// poll, open or cancelled before its pick.
  static EventStart? _start(Map<String, dynamic> row) {
    final at = row['starts_at'] as String?;
    if (at != null) return StartsAt(DateTime.parse(at));
    final on = row['starts_on'] as String?;
    if (on != null) return StartsOn(CalendarDay.parse(on));
    return null;
  }

  /// PostgREST embeds a one-to-one row as an object, or null when there is
  /// none; as a list if it can't tell the link is one-to-one.
  static bool _hasRow(Object? embedded) => switch (embedded) {
    Map() => true,
    List(:final isNotEmpty) => isNotEmpty,
    _ => false,
  };

  /// Runs a request, and turns its error into an [EventsFailure] by the
  /// error's code alone. No answer at all, or one that can't be read, is
  /// the server not reached.
  static Future<T> _call<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on EventsFailure {
      rethrow;
    } on PostgrestException catch (error) {
      throw EventsFailure(eventsProblemForCode(error.code));
    } on Exception {
      throw const EventsFailure(EventsProblem.unreachable);
    }
  }
}
