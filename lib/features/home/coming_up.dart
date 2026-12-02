import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../events/event_summary.dart';

/// How many events Coming up shows under Up next: MvpHome draws two, so
/// Home shows the next three events in all, as set 2's build notes say
/// ("Next 3 events"). See all opens the rest on the Events tab. The
/// birthday row is one more, not one of them (MvpHome draws two events and
/// the birthday).
const comingUpShown = 2;

/// The events Coming up lists (MvpHome): the [comingUpShown] first of the
/// date polls still picking a day, then those that come after [upNext] in
/// [upcoming], in the order they happen, cancelled ones included, struck
/// through with their chip (Sprint 5). A cancelled event before Up next
/// isn't among them, so the list keeps its order; it stays on the Events
/// tab.
///
/// A poll has no day, so it is never Up next; it leads Coming up, as it
/// leads Upcoming on the Events tab (Sprint 7, decision 2). With no Up
/// next, only polls, Coming up is the polls alone.
List<EventSummary> comingUpOf(
  List<EventSummary> upcoming,
  EventSummary? upNext,
) {
  final polls = [
    for (final each in upcoming)
      if (each.event.hasNoDay) each,
  ];
  final at = upNext == null
      ? upcoming.length
      : upcoming.indexWhere((each) => each.event.id == upNext.event.id);
  final dated = [
    for (final each in upcoming.skip(at + 1))
      if (!each.event.hasNoDay) each,
  ];
  return [...polls, ...dated].take(comingUpShown).toList();
}

/// Where the group's next birthday goes among Coming up's [events]
/// (`comingUpOf`), by its [day] on this phone's calendar: after the date
/// polls, which have no day, and after every event on that day or before
/// it, as MvpHome draws Dec 15's birthday after Thu 3 and Dec 12. An
/// event on the birthday's own day comes first.
int birthdayPlaceIn(
  List<EventSummary> events,
  CalendarDay day,
  PhoneTimeZone zone,
) {
  var at = 0;
  for (final each in events) {
    final event = each.event;
    if (!event.hasNoDay && event.datedStart.dayIn(zone).isAfter(day)) break;
    at++;
  }
  return at;
}
