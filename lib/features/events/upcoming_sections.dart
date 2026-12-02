import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../crew/next_birthday.dart';
import 'event_sections.dart';
import 'event_summary.dart';

/// One row of the Events tab's Upcoming: an event, or a birthday.
@immutable
sealed class UpcomingEntry {
  const UpcomingEntry();
}

/// An upcoming event's card.
final class UpcomingEventEntry extends UpcomingEntry {
  const UpcomingEventEntry(this.summary);

  final EventSummary summary;
}

/// A birthday within the month (`birthdaysSoon`), drawn as Home's row.
final class UpcomingBirthdayEntry extends UpcomingEntry {
  const UpcomingBirthdayEntry(this.birthday);

  final UpcomingBirthday birthday;
}

/// One heading's worth of Upcoming: This week, or one month, as
/// `EventSection`, holding birthdays among its events.
@immutable
class UpcomingSection {
  const UpcomingSection(this.month, this.entries);

  /// The first day of the month, or null for This week.
  final CalendarDay? month;

  /// In the order they happen.
  final List<UpcomingEntry> entries;
}

/// [events] under their headings, as `eventSections` puts them, with each
/// of [birthdays] (soonest first, `birthdaysSoon`) among them by its day:
/// under This week when it falls in this calendar week, or else under its
/// month, which gets a heading of its own when no event has one. Inside a
/// heading a birthday comes after the date polls and every event on its
/// day or before, as Home's Coming up places it (`birthdayPlaceIn`): an
/// event on the birthday's own day comes first. Two birthdays on one day
/// keep their order, by name.
List<UpcomingSection> upcomingSections(
  List<EventSummary> events,
  List<UpcomingBirthday> birthdays, {
  required CalendarDay today,
  required PhoneTimeZone zone,
  required int firstWeekday,
}) {
  final sections = [
    for (final section in eventSections(
      events,
      today: today,
      zone: zone,
      firstWeekday: firstWeekday,
    ))
      UpcomingSection(section.month, [
        for (final summary in section.events) UpcomingEventEntry(summary),
      ]),
  ];
  final lastThisWeek = daysLeftInWeek(today, firstWeekday);
  for (final birthday in birthdays) {
    final day = birthday.next.day;
    final month = birthday.next.daysAway <= lastThisWeek
        ? null
        : CalendarDay(day.year, day.month, 1);
    var at = sections.indexWhere((section) => section.month == month);
    if (at < 0) {
      at = month == null
          ? 0
          : sections.indexWhere(
              (section) => section.month?.isAfter(month) ?? false,
            );
      if (at < 0) at = sections.length;
      sections.insert(at, UpcomingSection(month, []));
    }
    final entries = sections[at].entries;
    var place = 0;
    while (place < entries.length &&
        !(_dayOf(entries[place], zone)?.isAfter(day) ?? false)) {
      place++;
    }
    entries.insert(place, UpcomingBirthdayEntry(birthday));
  }
  return sections;
}

/// The day [entry] falls on in [zone]; null for a date poll with no day.
CalendarDay? _dayOf(UpcomingEntry entry, PhoneTimeZone zone) => switch (entry) {
  UpcomingEventEntry(:final summary) => summary.event.start?.dayIn(zone),
  UpcomingBirthdayEntry(:final birthday) => birthday.next.day,
};
