import 'package:flutter/foundation.dart';

/// How far apart a repeat's events are: `events.repeat_unit`.
enum RepeatUnit {
  day('day'),
  week('week'),

  /// The same nth weekday as the event ("First Thursday"); a fifth
  /// weekday is the last one of the later months.
  month('month'),

  /// The same date each year.
  year('year');

  const RepeatUnit(this.wireName);

  /// How `events.repeat_unit` stores it.
  final String wireName;

  /// The unit [wireName] stores. Throws a [FormatException] for any other
  /// text.
  static RepeatUnit fromWire(String wireName) {
    for (final unit in values) {
      if (unit.wireName == wireName) return unit;
    }
    throw FormatException('Not a repeat unit', wireName);
  }
}

/// How often an event repeats: every [every] [unit]s. Never is no repeat
/// at all (null), never one of these. The server makes the next event
/// after each one ends.
@immutable
class EventRepeat {
  const EventRepeat(this.unit, this.every) : assert(every >= 1, 'every >= 1');

  static const weekly = EventRepeat(RepeatUnit.week, 1);
  static const fortnightly = EventRepeat(RepeatUnit.week, 2);
  static const monthly = EventRepeat(RepeatUnit.month, 1);
  static const yearly = EventRepeat(RepeatUnit.year, 1);

  /// The repeat stored as [unit] and [every], or null for Never: both
  /// null, as the server keeps them together.
  static EventRepeat? fromWire(String? unit, int? every) =>
      unit == null || every == null
      ? null
      : EventRepeat(RepeatUnit.fromWire(unit), every);

  final RepeatUnit unit;
  final int every;

  @override
  bool operator ==(Object other) =>
      other is EventRepeat && other.unit == unit && other.every == every;

  @override
  int get hashCode => Object.hash(unit, every);

  @override
  String toString() => 'EventRepeat(${unit.name}, $every)';
}
