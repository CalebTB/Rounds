import '../../core/clock/phone_time_zone.dart';
import 'event.dart';
import 'event_start.dart';
import 'event_summary.dart';

/// The order events happen in on this phone: by the day each falls on in
/// [zone], an all-day event before the timed ones on its day, timed ones by
/// their moment, and any left tied by when they were made, then by id.
Comparator<Event> phoneOrder(PhoneTimeZone zone) => (a, b) {
  final byDay = a.start.dayIn(zone).compareTo(b.start.dayIn(zone));
  if (byDay != 0) return byDay;
  final byStart = switch ((a.start, b.start)) {
    (StartsOn(), StartsAt()) => -1,
    (StartsAt(), StartsOn()) => 1,
    (StartsAt(moment: final first), StartsAt(moment: final second)) =>
      first.compareTo(second),
    (StartsOn(), StartsOn()) => 0,
  };
  if (byStart != 0) return byStart;
  final byMade = a.createdAt.compareTo(b.createdAt);
  return byMade != 0 ? byMade : a.id.compareTo(b.id);
};

/// The soonest of [upcoming] that is still on: Home's Up next, and the one
/// coral date tile on the Events tab. Null when every one is cancelled.
EventSummary? upNextOf(List<EventSummary> upcoming) {
  for (final summary in upcoming) {
    if (!summary.event.isCancelled) return summary;
  }
  return null;
}
