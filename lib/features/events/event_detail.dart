import 'package:flutter/foundation.dart';

import 'event.dart';
import 'rsvp_response.dart';

/// An event as its page needs it: the event, and every answer so far.
///
/// Someone with no answer has no entry. "No reply" is the group's active
/// members (`CrewGroup.members`) less everyone who answered.
@immutable
class EventDetail {
  const EventDetail({required this.event, required this.answers});

  final Event event;

  /// Each answer by the person's id, in the order they were last given,
  /// earliest first: the order Who's coming shows faces in.
  final Map<String, RsvpResponse> answers;

  /// [personId]'s answer, or null when they haven't answered.
  RsvpResponse? answerOf(String? personId) => answers[personId];

  /// How many gave [response].
  int count(RsvpResponse response) =>
      answers.values.where((answer) => answer == response).length;

  /// The ids of everyone who gave [response], in [answers]' order.
  List<String> idsAnswering(RsvpResponse response) => [
    for (final entry in answers.entries)
      if (entry.value == response) entry.key,
  ];

  @override
  bool operator ==(Object other) =>
      other is EventDetail &&
      other.event == event &&
      mapEquals(other.answers, answers) &&
      listEquals(other.answers.keys.toList(), answers.keys.toList());

  @override
  int get hashCode => Object.hash(
    event,
    Object.hashAll([
      for (final entry in answers.entries) Object.hash(entry.key, entry.value),
    ]),
  );

  @override
  String toString() => 'EventDetail(${event.title}, ${answers.length} answers)';
}
