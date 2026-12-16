import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../events/event_start.dart';
import '../events/rsvp_response.dart';

/// Where an event on a chat card stands (Chat piece 5): `open` for one
/// with its day, `polling` while a date poll picks it, `cancelled` once
/// called off, when its card dims.
enum ChatCardState {
  open('open'),
  polling('polling'),
  cancelled('cancelled');

  const ChatCardState(this.wireName);

  final String wireName;

  static ChatCardState fromWire(Object? name) {
    for (final state in values) {
      if (state.wireName == name) return state;
    }
    throw FormatException('Not a chat card state', name);
  }
}

/// One offered day on a date poll's card (V2ChatCardPoll): how many can,
/// and the reader's own vote.
@immutable
class ChatCardDay {
  const ChatCardDay({
    required this.optionId,
    required this.start,
    required this.can,
    this.mine,
  });

  /// `days[]` as `chat_card_events` returns it: `option_id`, `starts_at` or
  /// `starts_on`, `can`, `mine`.
  factory ChatCardDay.fromJson(Map<String, dynamic> json) => ChatCardDay(
    optionId: json['option_id'] as String,
    start: _start(json),
    can: json['can'] as int,
    mine: json['mine'] as bool?,
  );

  final String optionId;

  /// The day, with the poll's time when it has one.
  final EventStart start;

  /// How many can.
  final int can;

  /// The reader's vote: true Can, false Can't, null not yet.
  final bool? mine;

  @override
  bool operator ==(Object other) =>
      other is ChatCardDay &&
      other.optionId == optionId &&
      other.start == start &&
      other.can == can &&
      other.mine == mine;

  @override
  int get hashCode => Object.hash(optionId, start, can, mine);
}

/// An event as a chat card shows it (Chat piece 5: V2ChatCardRsvp,
/// V2ChatCardPoll, V2ChatCardGone), one row of `chat_card_events` (Part
/// A), with the shape Part G's note agrees. Counts and faces leave out
/// the people the reader blocked.
@immutable
class ChatCardEvent {
  const ChatCardEvent({
    required this.eventId,
    required this.hostId,
    required this.title,
    required this.state,
    required this.counts,
    required this.faces,
    required this.answered,
    required this.asked,
    this.start,
    this.placeName,
    this.address,
    this.myAnswer,
    this.days,
  });

  /// One row: `event_id`, `host_id`, `title`, `state`, `starts_at`,
  /// `starts_on`, `place_name`, `address`, `going`, `maybe`, `no`,
  /// `going_faces`, `maybe_faces`, `no_faces`, `my_answer`, `answered`,
  /// `asked` and `days`.
  ///
  /// Throws a [FormatException] or a [TypeError] for a row it can't read.
  factory ChatCardEvent.fromRow(Map<String, dynamic> row) {
    final days = row['days'] as List<dynamic>?;
    final answer = row['my_answer'] as String?;
    return ChatCardEvent(
      eventId: row['event_id'] as String,
      hostId: row['host_id'] as String,
      title: row['title'] as String,
      state: ChatCardState.fromWire(row['state']),
      start: row['starts_at'] == null && row['starts_on'] == null
          ? null
          : _start(row),
      placeName: row['place_name'] as String?,
      address: row['address'] as String?,
      counts: {
        for (final response in RsvpResponse.values)
          response: row[response.wireName] as int,
      },
      faces: {
        for (final response in RsvpResponse.values)
          response: [
            for (final id in row['${response.wireName}_faces'] as List<dynamic>)
              id as String,
          ],
      },
      myAnswer: answer == null ? null : RsvpResponse.fromWire(answer),
      answered: row['answered'] as int,
      asked: row['asked'] as int,
      days: days == null
          ? null
          : [
              for (final day in days)
                ChatCardDay.fromJson(day as Map<String, dynamic>),
            ],
    );
  }

  final String eventId;

  /// Its host: piece 6's "haven't answered" row shows to them alone.
  final String hostId;

  final String title;
  final ChatCardState state;

  /// When it starts; null while it is a date poll.
  final EventStart? start;

  final String? placeName;
  final String? address;

  /// How many gave each answer.
  final Map<RsvpResponse, int> counts;

  /// Up to five people for each answer, by profile id, newest first.
  final Map<RsvpResponse, List<String>> faces;

  /// The reader's own answer, or null for none yet.
  final RsvpResponse? myAnswer;

  /// How many answered: an RSVP for an event, a vote for a date poll.
  final int answered;

  /// How many can answer it: "6 of 9 answered".
  final int asked;

  /// A date poll's days, earliest first; null unless [state] is polling.
  final List<ChatCardDay>? days;

  @override
  bool operator ==(Object other) =>
      other is ChatCardEvent &&
      other.eventId == eventId &&
      other.hostId == hostId &&
      other.title == title &&
      other.state == state &&
      other.start == start &&
      other.placeName == placeName &&
      other.address == address &&
      mapEquals(other.counts, counts) &&
      _sameFaces(other.faces, faces) &&
      other.myAnswer == myAnswer &&
      other.answered == answered &&
      other.asked == asked &&
      listEquals(other.days, days);

  @override
  int get hashCode => Object.hash(
    eventId,
    hostId,
    title,
    state,
    start,
    placeName,
    address,
    myAnswer,
    answered,
    asked,
  );

  static bool _sameFaces(
    Map<RsvpResponse, List<String>> a,
    Map<RsvpResponse, List<String>> b,
  ) =>
      a.length == b.length &&
      a.entries.every((entry) => listEquals(b[entry.key], entry.value));
}

EventStart _start(Map<String, dynamic> json) {
  final at = json['starts_at'];
  if (at is String) return StartsAt(DateTime.parse(at).toUtc());
  return StartsOn(CalendarDay.parse(json['starts_on'] as String));
}
