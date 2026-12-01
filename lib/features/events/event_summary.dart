import 'package:flutter/foundation.dart';

import '../poll/poll_detail.dart';
import 'event.dart';
import 'event_detail.dart';
import 'rsvp_response.dart';

/// An event as the Events tab and Home's Up next card show it: the event,
/// your own answer, how many gave each answer, who is going, for the
/// faces, and the guests they bring. A date poll carries its days and
/// votes too, for its card's "Vote" (Sprint 7).
@immutable
class EventSummary {
  const EventSummary({
    required this.event,
    required this.myAnswer,
    required this.goingCount,
    required this.maybeCount,
    required this.noCount,
    required this.goingIds,
    this.guests = const {},
    this.poll,
    this.answeredPoll = false,
  });

  /// [detail] as [personId] sees it in a list.
  factory EventSummary.of(EventDetail detail, String? personId) => EventSummary(
    event: detail.event,
    myAnswer: detail.answerOf(personId),
    goingCount: detail.count(RsvpResponse.going),
    maybeCount: detail.count(RsvpResponse.maybe),
    noCount: detail.count(RsvpResponse.no),
    goingIds: detail.idsAnswering(RsvpResponse.going),
    guests: detail.guests,
    poll: detail.poll,
    answeredPoll: detail.poll?.hasAnswered(personId) ?? false,
  );

  /// The same with [answer] as the signed-in person's own, as a card on
  /// Home shows a pick while it saves. The counts stay the list's.
  EventSummary withAnswer(RsvpResponse? answer) => EventSummary(
    event: event,
    myAnswer: answer,
    goingCount: goingCount,
    maybeCount: maybeCount,
    noCount: noCount,
    goingIds: goingIds,
    guests: guests,
    poll: poll,
    answeredPoll: answeredPoll,
  );

  final Event event;

  /// The signed-in person's answer, or null when they haven't answered:
  /// the card shows Reply.
  final RsvpResponse? myAnswer;

  final int goingCount;
  final int maybeCount;
  final int noCount;

  /// The ids of everyone going, in the order they last answered, earliest
  /// first. [goingCount] of them.
  final List<String> goingIds;

  /// How many guests each person going brings, by the person's id; someone
  /// bringing none has no entry (`EventDetail.guests`).
  final Map<String, int> guests;

  /// The days a date poll offers and everyone's votes, or null for an
  /// event that was never a poll (`EventDetail.poll`).
  final PollDetail? poll;

  /// Whether the signed-in person has voted on any of [poll]'s days: until
  /// then its card asks them to Vote (MvpEvents).
  final bool answeredPoll;

  @override
  bool operator ==(Object other) =>
      other is EventSummary &&
      other.event == event &&
      other.myAnswer == myAnswer &&
      other.goingCount == goingCount &&
      other.maybeCount == maybeCount &&
      other.noCount == noCount &&
      listEquals(other.goingIds, goingIds) &&
      mapEquals(other.guests, guests) &&
      other.poll == poll &&
      other.answeredPoll == answeredPoll;

  @override
  int get hashCode => Object.hash(
    event,
    myAnswer,
    goingCount,
    maybeCount,
    noCount,
    Object.hashAll(goingIds),
    Object.hashAllUnordered([
      for (final entry in guests.entries) Object.hash(entry.key, entry.value),
    ]),
    poll,
    answeredPoll,
  );

  @override
  String toString() =>
      'EventSummary(${event.title}, ${myAnswer?.name}, '
      '$goingCount/$maybeCount/$noCount)';
}
