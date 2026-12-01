import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import 'event_summary.dart';

/// One heading's worth of the Events tab (MvpEvents, MvpEventsPast): "This
/// week", or one month.
@immutable
class EventSection {
  const EventSection.thisWeek(this.events) : month = null;

  const EventSection.month(CalendarDay this.month, this.events);

  /// The first day of the month its events fall in, or null for This week.
  final CalendarDay? month;

  /// In the order they happen.
  final List<EventSummary> events;

  bool get isThisWeek => month == null;

  @override
  String toString() =>
      'EventSection(${month?.isoDate ?? 'this week'}, ${events.length})';
}

/// [upcoming], already in the order they happen on this phone, under their
/// headings (MvpEvents): This week first, for the days from [today] to the
/// end of this calendar week, then each month in turn.
///
/// The week starts on [firstWeekday], the day the phone's region starts it
/// (`DateTime.sunday` in the US, `DateTime.monday` in the UK), as a
/// calendar does. That is the board's This week: with today Saturday, Nov
/// 28, only that day is in it, and Thursday, Dec 3 is under December,
/// though its date tile reads THU (the tile names the weekday for today and
/// the seven days after it, `dateTileLabel`). So every event under This
/// week has a weekday tile, and the first days of next week keep theirs
/// under their month.
///
/// Each event's day is the one it falls on in [zone], as its tile shows.
List<EventSection> eventSections(
  List<EventSummary> upcoming, {
  required CalendarDay today,
  required PhoneTimeZone zone,
  required int firstWeekday,
}) {
  final lastThisWeek = daysLeftInWeek(today, firstWeekday);
  final thisWeek = <EventSummary>[];
  final months = <EventSection>[];
  for (final summary in upcoming) {
    // A date poll has no day yet: it leads This week, at the top of
    // Upcoming (Sprint 7, decision 2).
    final start = summary.event.start;
    if (start == null) {
      thisWeek.add(summary);
      continue;
    }
    final day = start.dayIn(zone);
    if (today.daysUntil(day) <= lastThisWeek) {
      thisWeek.add(summary);
      continue;
    }
    final month = CalendarDay(day.year, day.month, 1);
    if (months.isEmpty || months.last.month != month) {
      months.add(EventSection.month(month, []));
    }
    months.last.events.add(summary);
  }
  return [if (thisWeek.isNotEmpty) EventSection.thisWeek(thisWeek), ...months];
}

/// How many days are left in [today]'s week after today, for a week that
/// starts on [firstWeekday] (1, Monday, to 7, Sunday): 0 on its last day.
int daysLeftInWeek(CalendarDay today, int firstWeekday) {
  final sinceStart =
      (today.toDateTime().weekday - firstWeekday) % DateTime.daysPerWeek;
  return DateTime.daysPerWeek - 1 - sinceStart;
}

/// [past], already newest first, under a heading for each month
/// (MvpEventsPast: OCTOBER, then SEPTEMBER), newest month first. There is
/// no This week: every event in it is over. Each event's day is the one
/// it falls on in [zone], as its tile shows.
List<EventSection> pastSections(
  List<EventSummary> past, {
  required PhoneTimeZone zone,
}) {
  final months = <EventSection>[];
  for (final summary in past) {
    final day = summary.event.datedStart.dayIn(zone);
    final month = CalendarDay(day.year, day.month, 1);
    if (months.isEmpty || months.last.month != month) {
      months.add(EventSection.month(month, []));
    }
    months.last.events.add(summary);
  }
  return months;
}
