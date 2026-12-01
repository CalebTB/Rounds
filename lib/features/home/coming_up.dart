import '../events/event_summary.dart';

/// How many events Coming up shows under Up next: MvpHome draws two, so
/// Home shows the next three events in all, as set 2's build notes say
/// ("Next 3 events"). See all opens the rest on the Events tab.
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
