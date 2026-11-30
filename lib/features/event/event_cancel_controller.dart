import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';

/// How a cancel ended.
sealed class CancelOutcome {
  const CancelOutcome();
}

/// The event is cancelled.
final class EventCancelled extends CancelOutcome {
  const EventCancelled();
}

/// Not cancelled, for [problem].
final class EventNotCancelled extends CancelOutcome {
  const EventNotCancelled(this.problem);

  final EventsProblem problem;
}

/// Nothing was sent: a cancel was already on its way.
final class CancelSkipped extends CancelOutcome {
  const CancelSkipped();
}

/// Cancelling one event, by the event's id: true while it is sent.
final eventCancelProvider = NotifierProvider.autoDispose
    .family<EventCancelController, bool, String>(EventCancelController.new);

/// Cancels [eventId] for its host (`EventsRepository.cancel`).
///
/// Once it lands, the event and the group's lists are read again, so the
/// page shows it cancelled and the lists strike it through. A second
/// cancel while one is sending sends nothing.
class EventCancelController extends Notifier<bool> {
  EventCancelController(this.eventId);

  final String eventId;

  @override
  bool build() => false;

  /// Sends the cancel, giving up after `LoadingTiming.giveUpAfter`.
  Future<CancelOutcome> cancel() async {
    if (state) return const CancelSkipped();
    final events = ref.read(eventsRepositoryProvider);
    final groupId = ref.read(currentGroupIdProvider);
    // The send and what follows it finish, even if the page goes.
    final stay = ref.keepAlive();
    state = true;
    try {
      await events.cancel(eventId).timeout(LoadingTiming.giveUpAfter);
      ref.invalidate(eventDetailProvider(eventId));
      if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
      return const EventCancelled();
    } on EventsFailure catch (failure) {
      return EventNotCancelled(failure.problem);
    } on TimeoutException {
      return const EventNotCancelled(EventsProblem.unreachable);
    } finally {
      state = false;
      stay.close();
    }
  }
}
