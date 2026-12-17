import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/setup/setup_gate.dart';
import '../events/event_order.dart';
import '../events/event_summary.dart';
import '../events/events_providers.dart';
import 'coming_up.dart';

/// The plan on Home whose three choices the tour's Reply stop points at
/// (tour-1, "The pick", stop 4): Up next while it waits on your answer,
/// or else the first under Coming up that does, as Home lays them out
/// (`upNextOf`, `comingUpOf`). Null when none waits, so the stop doesn't
/// show.
///
/// Read from the group's upcoming list alone, not from an answer just
/// picked in a card, so the card holding the tour's anchor stays the same
/// while its choices fold away; once folded they aren't built, and the
/// tour skips the stop. The stop's `showsWhen` reads that pick too.
final homeReplyTargetProvider = Provider.autoDispose<String?>((ref) {
  final groupId = ref.watch(currentGroupIdProvider);
  if (groupId == null) return null;
  final upcoming = ref.watch(upcomingEventsProvider(groupId)).value;
  return upcoming == null ? null : homeReplyTargetOf(upcoming);
});

/// The id of the plan in [upcoming] whose choices Home shows first: Up
/// next, then Coming up's, the first still waiting on your answer. A date
/// poll has no choices on Home and a cancelled plan can't be answered.
String? homeReplyTargetOf(List<EventSummary> upcoming) {
  final upNext = upNextOf(upcoming);
  for (final summary in [?upNext, ...comingUpOf(upcoming, upNext)]) {
    final event = summary.event;
    if (summary.myAnswer == null && !event.isCancelled && !event.hasNoDay) {
      return event.id;
    }
  }
  return null;
}
