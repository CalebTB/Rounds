import '../../../core/clock/calendar_day.dart';
import '../../events/event.dart';
import '../../events/event_repeat.dart';
import '../../events/event_start.dart';
import '../../events/event_summary.dart';
import '../../events/rsvp_response.dart';
import '../../poll/poll_detail.dart';
import '../../poll/poll_option.dart';

/// Home's upcoming events as JSON, for the saved plans on the phone: each
/// event with its answers, and a date poll's days and votes.
///
/// Reading throws a [FormatException] or a [TypeError] for anything
/// [eventSummaryToJson] didn't write.
abstract final class EventJson {
  static Map<String, Object?> eventSummaryToJson(EventSummary summary) => {
    'event': _eventToJson(summary.event),
    'my_answer': summary.myAnswer?.wireName,
    'going': summary.goingCount,
    'maybe': summary.maybeCount,
    'no': summary.noCount,
    'going_ids': summary.goingIds,
    'guests': summary.guests,
    'poll': switch (summary.poll) {
      final PollDetail poll => _pollToJson(poll),
      null => null,
    },
    'answered_poll': summary.answeredPoll,
  };

  static EventSummary eventSummaryFromJson(Map<String, dynamic> json) =>
      EventSummary(
        event: _eventFromJson(json['event'] as Map<String, dynamic>),
        myAnswer: switch (json['my_answer']) {
          final String answer => RsvpResponse.fromWire(answer),
          _ => null,
        },
        goingCount: json['going'] as int,
        maybeCount: json['maybe'] as int,
        noCount: json['no'] as int,
        goingIds: [
          for (final id in json['going_ids'] as List<dynamic>) id as String,
        ],
        guests: {
          for (final entry in (json['guests'] as Map<String, dynamic>).entries)
            entry.key: entry.value as int,
        },
        poll: switch (json['poll']) {
          final Map<String, dynamic> poll => _pollFromJson(poll),
          _ => null,
        },
        answeredPoll: json['answered_poll'] as bool,
      );

  static Map<String, Object?> _eventToJson(Event event) => {
    'id': event.id,
    'group_id': event.groupId,
    'circle_id': event.circleId,
    'creator_id': event.creatorId,
    'title': event.title,
    'note': event.note,
    'start': switch (event.start) {
      final EventStart start => _startToJson(start),
      null => null,
    },
    'ends_at': event.endsAt?.toIso8601String(),
    'place_name': event.placeName,
    'address': event.address,
    'secret_santa': event.secretSanta,
    'bring_list_on': event.bringListOn,
    'guests_on': event.guestsOn,
    'created_at': event.createdAt.toIso8601String(),
    'status': event.status.wireName,
    'cancelled_at': event.cancelledAt?.toIso8601String(),
    'repeat_unit': event.repeat?.unit.wireName,
    'repeat_every': event.repeat?.every,
    'time_zone': event.timeZone,
    'series_id': event.seriesId,
  };

  static Event _eventFromJson(Map<String, dynamic> json) => Event(
    id: json['id'] as String,
    groupId: json['group_id'] as String?,
    circleId: json['circle_id'] as String?,
    guestsOn: json['guests_on'] as bool? ?? false,
    creatorId: json['creator_id'] as String,
    title: json['title'] as String,
    note: json['note'] as String?,
    start: switch (json['start']) {
      final Map<String, dynamic> start => _startFromJson(start),
      _ => null,
    },
    endsAt: _maybeTime(json['ends_at']),
    placeName: json['place_name'] as String?,
    address: json['address'] as String?,
    secretSanta: json['secret_santa'] as bool,
    bringListOn: json['bring_list_on'] as bool,
    createdAt: DateTime.parse(json['created_at'] as String),
    status: EventStatus.fromWire(json['status'] as String),
    cancelledAt: _maybeTime(json['cancelled_at']),
    repeat: EventRepeat.fromWire(
      json['repeat_unit'] as String?,
      json['repeat_every'] as int?,
    ),
    timeZone: json['time_zone'] as String?,
    seriesId: json['series_id'] as String?,
  );

  /// A moment as `{"at": …}`, a day with no time as `{"on": "yyyy-MM-dd"}`.
  static Map<String, Object?> _startToJson(EventStart start) => switch (start) {
    StartsAt(:final moment) => {'at': moment.toIso8601String()},
    StartsOn(:final day) => {'on': day.isoDate},
  };

  static EventStart _startFromJson(Map<String, dynamic> json) =>
      switch ((json['at'], json['on'])) {
        (final String at, _) => StartsAt(DateTime.parse(at)),
        (_, final String on) => StartsOn(CalendarDay.parse(on)),
        _ => throw const FormatException('Not an event start'),
      };

  static Map<String, Object?> _pollToJson(PollDetail poll) => {
    'options': [
      for (final option in poll.options)
        {'id': option.id, 'start': _startToJson(option.start)},
    ],
    'votes': poll.votes,
    'voted_at': {
      for (final entry in poll.votedAt.entries)
        entry.key: entry.value.toIso8601String(),
    },
  };

  static PollDetail _pollFromJson(Map<String, dynamic> json) => PollDetail(
    options: [
      for (final option in json['options'] as List<dynamic>)
        PollOption(
          id: (option as Map<String, dynamic>)['id'] as String,
          start: _startFromJson(option['start'] as Map<String, dynamic>),
        ),
    ],
    votes: {
      for (final day in (json['votes'] as Map<String, dynamic>).entries)
        day.key: {
          for (final vote in (day.value as Map<String, dynamic>).entries)
            vote.key: vote.value as bool,
        },
    },
    votedAt: {
      for (final entry in (json['voted_at'] as Map<String, dynamic>).entries)
        entry.key: DateTime.parse(entry.value as String),
    },
  );

  static DateTime? _maybeTime(Object? text) => switch (text) {
    final String at => DateTime.parse(at),
    _ => null,
  };
}
