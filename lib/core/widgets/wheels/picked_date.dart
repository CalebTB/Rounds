import 'package:flutter/foundation.dart';

/// A column of the date wheel.
enum DatePart { month, day, year }

/// A day picked on the date wheel: a month and a day, and a year unless it
/// is a birthday given without one.
@immutable
class PickedDate {
  const PickedDate({required this.month, required this.day, this.year});

  /// The day [date] falls on, on the phone's clock.
  PickedDate.of(DateTime date)
    : month = date.month,
      day = date.day,
      year = date.year;

  /// 1 to 12.
  final int month;

  /// 1 to the last day [month] has.
  final int day;

  /// Null for a birthday with the year left off.
  final int? year;

  /// The day at midnight on the phone's clock. Only for a date with its
  /// year, such as an event's.
  DateTime get asDateTime => DateTime(year!, month, day);

  @override
  bool operator ==(Object other) =>
      other is PickedDate &&
      other.month == month &&
      other.day == day &&
      other.year == year;

  @override
  int get hashCode => Object.hash(month, day, year);

  @override
  String toString() => 'PickedDate($month/$day/${year ?? '-'})';
}
