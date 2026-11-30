import 'package:flutter/foundation.dart';

/// An event as the phone's own add-event screen is filled in with it
/// (decision 10): its [title], when it starts and ends, where, and a note.
///
/// An [allDay] entry starts at the start of its day on this phone and ends
/// at the start of the next.
@immutable
class CalendarEntry {
  const CalendarEntry({
    required this.title,
    required this.start,
    required this.end,
    this.allDay = false,
    this.location,
    this.note,
  });

  final String title;

  /// Exact moments.
  final DateTime start;
  final DateTime end;
  final bool allDay;
  final String? location;
  final String? note;

  @override
  bool operator ==(Object other) =>
      other is CalendarEntry &&
      other.title == title &&
      other.start == start &&
      other.end == end &&
      other.allDay == allDay &&
      other.location == location &&
      other.note == note;

  @override
  int get hashCode => Object.hash(title, start, end, allDay, location, note);

  @override
  String toString() =>
      'CalendarEntry($title, $start – $end${allDay ? ', all day' : ''})';
}
