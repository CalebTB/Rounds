import '../../core/clock/phone_time_zone.dart';
import 'event.dart';
import 'event_start.dart';
import 'event_summary.dart';

/// The order events happen in on this phone: date polls with no day yet
/// first (Sprint 7, decision 2), then by the day each falls on in [zone],
/// an all-day event before the timed ones on its day, timed ones by their
/// moment, and any left tied by when they were made, then by id.
Comparator<Event> phoneOrder(PhoneTimeZone zone) => (a, b) {
  final aStart = a.start;
  final bStart = b.start;
  if (aStart == null || bStart == null) {
    if (aStart != null) return 1;
    if (bStart != null) return -1;
    return _byMade(a, b);
  }
  final byDay = aStart.dayIn(zone).compareTo(bStart.dayIn(zone));
  if (byDay != 0) return byDay;
  final byStart = switch ((aStart, bStart)) {
    (StartsOn(), StartsAt()) => -1,
    (StartsAt(), StartsOn()) => 1,
    (StartsAt(moment: final first), StartsAt(moment: final second)) =>
      first.compareTo(second),
    (StartsOn(), StartsOn()) => 0,
  };
  return byStart != 0 ? byStart : _byMade(a, b);
};

int _byMade(Event a, Event b) {
  final byMade = a.createdAt.compareTo(b.createdAt);
  return byMade != 0 ? byMade : a.id.compareTo(b.id);
}

/// The soonest of [upcoming] that is still on and has a day: Home's Up
/// next, and the one coral date tile on the Events tab. A date poll is
/// never Up next (Sprint 7, decision 2). Null when there is none.
EventSummary? upNextOf(List<EventSummary> upcoming) {
  for (final summary in upcoming) {
    final event = summary.event;
    if (!event.isCancelled && !event.hasNoDay) return summary;
  }
  return null;
}
