import 'package:flutter/foundation.dart';

import 'event.dart';
import 'event_detail.dart';
import 'rsvp_response.dart';

/// An event as the Events tab and Home's Up next card show it: the event,
/// your own answer, how many gave each answer, and who is going, for the
/// faces.
@immutable
class EventSummary {
  const EventSummary({
    required this.event,
    required this.myAnswer,
    required this.goingCount,
    required this.maybeCount,
    required this.noCount,
    required this.goingIds,
  });

  /// [detail] as [personId] sees it in a list.
  factory EventSummary.of(EventDetail detail, String? personId) => EventSummary(
    event: detail.event,
    myAnswer: detail.answerOf(personId),
    goingCount: detail.count(RsvpResponse.going),
    maybeCount: detail.count(RsvpResponse.maybe),
    noCount: detail.count(RsvpResponse.no),
    goingIds: detail.idsAnswering(RsvpResponse.going),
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

  @override
  bool operator ==(Object other) =>
      other is EventSummary &&
      other.event == event &&
      other.myAnswer == myAnswer &&
      other.goingCount == goingCount &&
      other.maybeCount == maybeCount &&
      other.noCount == noCount &&
      listEquals(other.goingIds, goingIds);

  @override
  int get hashCode => Object.hash(
    event,
    myAnswer,
    goingCount,
    maybeCount,
    noCount,
    Object.hashAll(goingIds),
  );

  @override
  String toString() =>
      'EventSummary(${event.title}, ${myAnswer?.name}, '
      '$goingCount/$maybeCount/$noCount)';
}
