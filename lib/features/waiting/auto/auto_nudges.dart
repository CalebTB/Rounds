import 'package:flutter/foundation.dart';

/// How often at most Rounds asks one person about one event by itself
/// (nudges-1, Decided 8): the server's `auto_nudge_every_days`.
enum AutoNudgePace {
  /// Once a day: "The most Rounds will ask".
  daily(1),

  /// Every 2 days: "A gentler pace". What it starts on (V2NudgeAuto).
  everyTwoDays(2),

  /// Once a week: "For plans that are far off".
  weekly(7);

  const AutoNudgePace(this.days);

  /// The number of days the server stores.
  final int days;

  /// The pace [days] is. Throws a [FormatException] for any other number.
  static AutoNudgePace ofDays(int days) => values.firstWhere(
    (pace) => pace.days == days,
    orElse: () => throw FormatException('auto_nudge_every_days', days),
  );
}

/// One event's automatic nudges (V2NudgeAuto): what Rounds asks about by
/// itself, and how often at most. Off until the host turns one on; all
/// three off is off, and keeps its pace for next time.
@immutable
class AutoNudges {
  const AutoNudges({
    required this.answers,
    required this.payments,
    required this.bring,
    required this.pace,
  });

  /// What a new event has: nothing asked, every 2 days at most.
  static const off = AutoNudges(
    answers: false,
    payments: false,
    bring: false,
    pace: AutoNudgePace.everyTwoDays,
  );

  /// People who haven't said if they're coming.
  final bool answers;

  /// People who still owe for this event.
  final bool payments;

  /// The bring list, while things still need someone.
  final bool bring;

  final AutoNudgePace pace;

  /// Whether Rounds asks about anything.
  bool get isOn => answers || payments || bring;

  AutoNudges copyWith({
    bool? answers,
    bool? payments,
    bool? bring,
    AutoNudgePace? pace,
  }) => AutoNudges(
    answers: answers ?? this.answers,
    payments: payments ?? this.payments,
    bring: bring ?? this.bring,
    pace: pace ?? this.pace,
  );

  @override
  bool operator ==(Object other) =>
      other is AutoNudges &&
      other.answers == answers &&
      other.payments == payments &&
      other.bring == bring &&
      other.pace == pace;

  @override
  int get hashCode => Object.hash(answers, payments, bring, pace);

  @override
  String toString() =>
      'AutoNudges(answers: $answers, payments: $payments, bring: $bring, '
      '${pace.name})';
}
