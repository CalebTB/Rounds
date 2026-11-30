import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Which events the Events tab lists (MvpEvents, MvpEventsPast).
enum EventsView { upcoming, past }

/// The view the Events tab's Upcoming | Past switch has picked. It stays
/// while the app is open, so the tab comes back to the view it was left
/// on; Home's See all picks Upcoming.
final eventsViewProvider = NotifierProvider<EventsViewPick, EventsView>(
  EventsViewPick.new,
);

/// Holds [eventsViewProvider]'s pick.
class EventsViewPick extends Notifier<EventsView> {
  @override
  EventsView build() => EventsView.upcoming;

  void pick(EventsView view) => state = view;
}
