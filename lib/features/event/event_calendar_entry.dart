import '../../core/calendar/calendar_entry.dart';
import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../l10n/generated/app_localizations.dart';
import '../events/event.dart';
import '../events/event_start.dart';

/// How long a timed event runs in the phone's calendar: events keep a
/// start only (Sprint 2, decision 1; Sprint 5, decision 6), and a calendar
/// entry needs an end. Three hours holds an evening, a dinner or a game
/// night without running into the next day for most.
const calendarEventLength = Duration(hours: 3);

/// [event] as the phone's add-event screen is filled in with it (decision
/// 10): its title; a timed event from its start for [calendarEventLength];
/// a day with no time as an all-day entry on that day, the same date on
/// every phone, from the start of the day in [zone] to the start of the
/// next; the place's name and its address together as the location; and
/// the host's note.
CalendarEntry eventCalendarEntry(
  Event event, {
  required PhoneTimeZone zone,
  required AppLocalizations strings,
}) {
  final place = event.placeName;
  final address = event.address;
  final location = place != null && address != null
      ? strings.eventCalendarPlace(place, address)
      : place ?? address;
  return switch (event.datedStart) {
    StartsAt(:final moment) => CalendarEntry(
      title: event.title,
      start: moment,
      end: moment.add(calendarEventLength),
      location: location,
      note: event.note,
    ),
    StartsOn(:final day) => CalendarEntry(
      title: event.title,
      start: zone.momentAt(day),
      end: zone.momentAt(
        CalendarDay.of(day.toDateTime().add(const Duration(days: 1))),
      ),
      allDay: true,
      location: location,
      note: event.note,
    ),
  };
}
