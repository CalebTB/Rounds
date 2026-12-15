import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/clock_time.dart';

/// What the plan reader found in a message (Chat piece 4, Builds 2): a
/// name, days, a time, an amount and something someone will bring. Every
/// part is optional; a message with nothing to find reads as [nothing].
///
/// The forms fill in from it (Chat piece 4, Builds 3 to 6), and piece 6's
/// chips read which of them it holds. Whatever it gets wrong, the person
/// fixes in the form: nothing is made from a reading without a tap.
@immutable
class PlanReading {
  const PlanReading({
    this.name,
    this.days = const [],
    this.time,
    this.amountCents,
    this.bringItem,
  });

  /// A message with nothing in it to read.
  static const nothing = PlanReading();

  /// What the plan is called: "Leftovers lunch" from "Leftovers lunch
  /// Sunday at 1?", "Ice and drinks" from "I paid $40 for ice and drinks".
  /// Its first letter is a capital. Not cut to any length: the form that
  /// takes it cuts it to its field's limit.
  final String? name;

  /// The days named, earliest first, each once: one goes to an event, two
  /// or more to a date poll.
  final List<CalendarDay> days;

  /// The time of day named, on the phone's clock.
  final ClockTime? time;

  /// The amount named, in cents: `4000` for "$40".
  final int? amountCents;

  /// What someone will bring: "Chips" from "I'll bring chips too", with
  /// its first letter a capital.
  final String? bringItem;

  /// Whether it names two or more days, for a date poll.
  bool get manyDays => days.length > 1;

  /// Whether it found anything at all.
  bool get isEmpty =>
      name == null &&
      days.isEmpty &&
      time == null &&
      amountCents == null &&
      bringItem == null;

  @override
  bool operator ==(Object other) =>
      other is PlanReading &&
      other.name == name &&
      listEquals(other.days, days) &&
      other.time == time &&
      other.amountCents == amountCents &&
      other.bringItem == bringItem;

  @override
  int get hashCode =>
      Object.hash(name, Object.hashAll(days), time, amountCents, bringItem);

  @override
  String toString() =>
      'PlanReading(name: $name, days: $days, time: $time, '
      'amountCents: $amountCents, bringItem: $bringItem)';
}
