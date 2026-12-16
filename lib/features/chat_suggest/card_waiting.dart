import 'package:flutter/foundation.dart';

import '../../core/theme/theme.dart';

/// Someone who hasn't answered an event, as the host's row on its chat
/// card shows them: their face and name (V2ChatCardWaiting).
@immutable
class CardWaitingPerson {
  const CardWaitingPerson({
    required this.id,
    required this.name,
    this.nudgedAt,
  });

  /// One of `event_waiting`'s `answer` list: `user_id`, `display_name`,
  /// `nudged_at`.
  factory CardWaitingPerson.fromJson(Map<String, dynamic> json) =>
      CardWaitingPerson(
        id: json['user_id'] as String,
        name: json['display_name'] as String,
        nudgedAt: _moment(json['nudged_at']),
      );

  final String id;
  final String name;

  /// Their last answer nudge about the event, from anyone, any way.
  final DateTime? nudgedAt;

  @override
  bool operator ==(Object other) =>
      other is CardWaitingPerson &&
      other.id == id &&
      other.name == name &&
      other.nudgedAt == nudgedAt;

  @override
  int get hashCode => Object.hash(id, name, nudgedAt);
}

/// Who an event is still waiting on for an answer, and when the host's
/// Nudge comes back: the answers half of nudges-1's `event_waiting`, the
/// host's Who hasn't, which Chat piece 6's card row reads.
@immutable
class CardWaiting {
  const CardWaiting({required this.people, this.nudgeAllBackAt});

  /// `event_waiting(event_id)`'s answer: its `answer` list and
  /// `nudge_all_back_at`. The pay and bring lists stay on Who hasn't
  /// (chat-6 plan, Decided).
  ///
  /// Throws a [TypeError] or a [FormatException] for an answer it can't
  /// read.
  factory CardWaiting.fromJson(Map<String, dynamic> json) => CardWaiting(
    people: [
      for (final person in json['answer'] as List<dynamic>)
        CardWaitingPerson.fromJson(person as Map<String, dynamic>),
    ],
    nudgeAllBackAt: _moment(json['nudge_all_back_at']),
  );

  /// Who hasn't answered, by name.
  final List<CardWaitingPerson> people;

  /// When the host's Nudge all comes back, 24 hours after their last on
  /// this event, whatever it asked; null once it is ready.
  final DateTime? nudgeAllBackAt;

  /// When the row's Nudge comes back, as of [now]: the host's Nudge all's
  /// time, or, when every one of them already had an answer nudge in the
  /// last 24 hours from anyone (so a Nudge would send nothing), when the
  /// first of those runs out. Null when Nudge is ready now.
  DateTime? backAt(DateTime now) {
    DateTime? back = nudgeAllBackAt;
    if (back != null && !back.isAfter(now)) back = null;
    if (people.isEmpty) return back;
    DateTime? everyone;
    for (final person in people) {
      final at = person.nudgedAt;
      if (at == null) return back;
      final runsOut = at.add(NudgeTiming.onceIn);
      if (!runsOut.isAfter(now)) return back;
      if (everyone == null || runsOut.isBefore(everyone)) everyone = runsOut;
    }
    if (back == null || everyone!.isAfter(back)) return everyone;
    return back;
  }

  @override
  bool operator ==(Object other) =>
      other is CardWaiting &&
      listEquals(other.people, people) &&
      other.nudgeAllBackAt == nudgeAllBackAt;

  @override
  int get hashCode => Object.hash(Object.hashAll(people), nudgeAllBackAt);
}

DateTime? _moment(Object? value) =>
    value is String ? DateTime.parse(value).toUtc() : null;
