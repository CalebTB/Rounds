import 'package:flutter/foundation.dart';

import '../../core/theme/timing.dart';
import 'waiting_ask.dart';
import 'waiting_person.dart';

/// Who an event's host is waiting on (nudges-1, `event_waiting`): the
/// three lists of Who hasn't, how many people that is, and when Nudge all
/// comes back.
@immutable
class EventWaiting {
  const EventWaiting({
    this.answer = const [],
    this.pay = const [],
    this.bring = const [],
    this.peopleCount = 0,
    this.nudgeAllBackAt,
  });

  /// `event_waiting`'s answer, read from its jsonb.
  factory EventWaiting.fromJson(Map<String, dynamic> json) {
    List<WaitingPerson> list(WaitingAsk ask) => [
      for (final entry in json[ask.wire] as List<dynamic>? ?? const [])
        WaitingPerson.fromJson(entry as Map<String, dynamic>),
    ];
    final back = json['nudge_all_back_at'];
    return EventWaiting(
      answer: list(WaitingAsk.answer),
      pay: list(WaitingAsk.pay),
      bring: list(WaitingAsk.bring),
      peopleCount: (json['people_count'] as num?)?.toInt() ?? 0,
      nudgeAllBackAt: back is String ? DateTime.parse(back).toUtc() : null,
    );
  }

  /// No answer yet.
  final List<WaitingPerson> answer;

  /// Haven't paid, each with what they owe.
  final List<WaitingPerson> pay;

  /// Bringing nothing yet.
  final List<WaitingPerson> bring;

  /// How many people are on the lists, someone on two counted once.
  final int peopleCount;

  /// When the host's Nudge all on this event comes back, while it is
  /// within 24 hours of their last one; null when they may press it.
  final DateTime? nudgeAllBackAt;

  /// The list for [ask].
  List<WaitingPerson> listOf(WaitingAsk ask) => switch (ask) {
    WaitingAsk.answer => answer,
    WaitingAsk.pay => pay,
    WaitingAsk.bring => bring,
  };

  /// Whether Nudge all was pressed in the 24 hours before [now].
  bool nudgedAllBy(DateTime now) =>
      nudgeAllBackAt != null && nudgeAllBackAt!.isAfter(now);

  /// How many people on the lists were nudged since the host's last Nudge
  /// all, for "4 people got one push each": each counted once.
  int get nudgedCount {
    final back = nudgeAllBackAt;
    if (back == null) return 0;
    final since = back.subtract(NudgeTiming.onceIn);
    return {
      for (final ask in WaitingAsk.values)
        for (final person in listOf(ask))
          if (person.nudgedAt != null && !person.nudgedAt!.isBefore(since))
            person.id,
    }.length;
  }

  @override
  bool operator ==(Object other) =>
      other is EventWaiting &&
      listEquals(other.answer, answer) &&
      listEquals(other.pay, pay) &&
      listEquals(other.bring, bring) &&
      other.peopleCount == peopleCount &&
      other.nudgeAllBackAt == nudgeAllBackAt;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(answer),
    Object.hashAll(pay),
    Object.hashAll(bring),
    peopleCount,
    nudgeAllBackAt,
  );
}
