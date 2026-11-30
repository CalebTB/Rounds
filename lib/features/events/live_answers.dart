import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'events_providers.dart';

/// Hears answers to one event live, by the event's id, while something
/// watches it (`WhileShown`): each change reads the event again
/// (`eventDetailProvider`), quietly, keeping what shows while it does, so
/// Who's coming and the guest list follow without a pull down (Sprint 5).
///
/// Let go, it stops listening. With no connection it is quiet, and the
/// page still refreshes when it opens and when pulled down.
final liveEventAnswersProvider = Provider.autoDispose.family<void, String>((
  ref,
  eventId,
) {
  final changes = ref
      .watch(eventsRepositoryProvider)
      .answerChanges(eventId)
      .listen((_) => ref.invalidate(eventDetailProvider(eventId)));
  ref.onDispose(changes.cancel);
});

/// The same for any of the group's events, by the group's id: each change
/// reads the group's upcoming events again (`upcomingEventsProvider`), so
/// the Events tab's cards keep their counts.
final liveGroupAnswersProvider = Provider.autoDispose.family<void, String>((
  ref,
  groupId,
) {
  final changes = ref
      .watch(eventsRepositoryProvider)
      .groupAnswerChanges(groupId)
      .listen((_) => ref.invalidate(upcomingEventsProvider(groupId)));
  ref.onDispose(changes.cancel);
});
