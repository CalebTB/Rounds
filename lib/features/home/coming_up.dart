import '../events/event_summary.dart';

/// How many events Coming up shows under Up next: MvpHome draws two, so
/// Home shows the next three events in all, as set 2's build notes say
/// ("Next 3 events"). See all opens the rest on the Events tab.
const comingUpShown = 2;

/// The events Coming up lists (MvpHome): the [comingUpShown] that come
/// after [upNext] in [upcoming], in the order they happen, cancelled ones
/// included, struck through with their chip (Sprint 5). A cancelled event
/// before Up next isn't among them, so the list keeps its order; it stays
/// on the Events tab.
List<EventSummary> comingUpOf(
  List<EventSummary> upcoming,
  EventSummary upNext,
) {
  final at = upcoming.indexWhere((each) => each.event.id == upNext.event.id);
  return upcoming.skip(at + 1).take(comingUpShown).toList();
}
