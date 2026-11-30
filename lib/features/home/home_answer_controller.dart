import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../event/event_answer_controller.dart';
import '../events/events_providers.dart';
import '../events/events_repository.dart';
import '../events/rsvp_response.dart';

/// The signed-in person's answer to one event on Home, by the event's id,
/// while its card shows one the group's upcoming list doesn't hold yet:
/// the one just picked in the card, while it saves (Motion 5, "It moves
/// the moment you tap and saves behind it"), or the one put back when a
/// save failed. Null while the card shows the list's answer.
///
/// Home's own, not the event page's (`eventAnswerProvider`): that one
/// follows the event read on its own, which Home doesn't read, and Home
/// shows the answer from `upcomingEventsProvider`, so this waits for that
/// to land again.
final homeAnswerProvider = NotifierProvider.autoDispose
    .family<HomeAnswerController, PickedAnswer?, String>(
      HomeAnswerController.new,
    );

/// Picks and saves the signed-in person's answer to [eventId] from a card
/// on Home (`EventsRepository.answer`), with no guests: going from Home
/// keeps the guests already saved, and "Bringing anyone?" is on the event
/// page.
///
/// A pick shows at once and saves behind, each after the one before it,
/// so the last pick is the last saved. Once a save lands, the group's
/// upcoming events and the event are read again; when the upcoming events
/// land again with nothing still saving, the card shows their answer. A
/// save that fails, or runs past `LoadingTiming.giveUpAfter`, puts back
/// the last answer the server took.
class HomeAnswerController extends Notifier<PickedAnswer?> {
  HomeAnswerController(this.eventId);

  final String eventId;

  Future<void> _queue = Future.value();
  int _saving = 0;
  int _turn = 0;

  /// The answer the server holds, as far as Home knows.
  PickedAnswer? _held;

  @override
  PickedAnswer? build() {
    final groupId = ref.watch(currentGroupIdProvider);
    if (groupId != null) {
      // A fresh read of the list, after a save, a pull down or a live
      // change: show its answer, unless a pick is still saving.
      ref.listen(upcomingEventsProvider(groupId), (_, next) {
        if (next.isLoading || !next.hasValue) return;
        if (_saving == 0) state = null;
      });
    }
    return null;
  }

  /// Shows [response] at once and saves it behind. [listed] is the answer
  /// the card showed from the list before any pick, to put back if the
  /// save fails.
  ///
  /// Returns false when it didn't save and it is the latest pick: the
  /// answer has gone back, and the card says so. Otherwise true.
  Future<bool> pick(
    RsvpResponse response, {
    required RsvpResponse? listed,
  }) async {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null) return false;
    final events = ref.read(eventsRepositoryProvider);
    final groupId = ref.read(currentGroupIdProvider);
    // The save and what follows it finish, even if the card goes.
    final stay = ref.keepAlive();
    try {
      if (_saving == 0) _held = state ?? PickedAnswer(listed);
      _saving++;
      final turn = ++_turn;
      final answer = PickedAnswer(response);
      state = answer;
      final saving = _queue.then((_) => _send(events, personId, response));
      _queue = saving.then<void>((_) {}, onError: (Object _) {});
      var saved = false;
      try {
        saved = await saving;
      } finally {
        _saving--;
      }
      if (saved) _held = answer;
      final latest = turn == _turn;
      if (latest && !saved) state = _held;
      if (saved && _saving == 0) {
        ref.invalidate(eventDetailProvider(eventId));
        if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
      }
      return saved || !latest;
    } finally {
      stay.close();
    }
  }

  Future<bool> _send(
    EventsRepository events,
    String personId,
    RsvpResponse response,
  ) async {
    try {
      await events
          .answer(eventId, personId: personId, response: response)
          .timeout(LoadingTiming.giveUpAfter);
      return true;
    } on Exception {
      return false;
    }
  }
}
