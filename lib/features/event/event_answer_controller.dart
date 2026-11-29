import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../events/events_providers.dart';
import '../events/events_repository.dart';
import '../events/rsvp_response.dart';

/// An answer the event page shows in place of the one the event holds:
/// [response], null included, which is no answer.
@immutable
class PickedAnswer {
  const PickedAnswer(this.response);

  final RsvpResponse? response;

  @override
  bool operator ==(Object other) =>
      other is PickedAnswer && other.response == response;

  @override
  int get hashCode => response.hashCode;

  @override
  String toString() => 'PickedAnswer(${response?.name})';
}

/// The signed-in person's answer to one event, by the event's id, while
/// the page shows one the event doesn't hold yet: the one just picked,
/// while it saves (Motion 5, "It moves the moment you tap and saves behind
/// it"), or the one put back when a save failed (decision 4). Null while
/// the page shows the answer `eventDetailProvider` holds.
final eventAnswerProvider = NotifierProvider.autoDispose
    .family<EventAnswerController, PickedAnswer?, String>(
      EventAnswerController.new,
    );

/// Picks and saves the signed-in person's answer to [eventId]
/// (`EventsRepository.answer`).
///
/// A pick shows at once and saves behind, each after the one before it,
/// so the last pick is the last saved. Once a save lands, Events and
/// Home's lists are read again, and so is the event once nothing is still
/// saving; when the event lands again, the page shows its answer. A save
/// that fails, or runs past `LoadingTiming.giveUpAfter`, puts back the
/// last answer the server took.
class EventAnswerController extends Notifier<PickedAnswer?> {
  EventAnswerController(this.eventId);

  final String eventId;

  /// The saves so far, one after another.
  Future<void> _queue = Future.value();

  /// How many picks are still saving, and the latest pick's number.
  int _saving = 0;
  int _turn = 0;

  /// The answer the server holds, as far as this page knows: what to put
  /// back when a save fails.
  RsvpResponse? _held;

  /// Whether a save landed since the event was last asked for.
  bool _savedSince = false;

  @override
  PickedAnswer? build() {
    // A fresh read of the event, after a save or a pull down: show its
    // answer, unless a pick is still saving.
    ref.listen(eventDetailProvider(eventId), (_, next) {
      if (next.isLoading || next.hasError || !next.hasValue) return;
      if (_saving == 0) state = null;
    });
    return null;
  }

  /// The answer the page shows now.
  RsvpResponse? get _shown {
    final picked = state;
    if (picked != null) return picked.response;
    final personId = ref.read(currentPersonProvider)?.id;
    return ref.read(eventDetailProvider(eventId)).value?.answerOf(personId);
  }

  /// Shows [response] as the signed-in person's answer at once, and saves
  /// it behind.
  ///
  /// Returns false when it didn't save and it is the latest pick: the
  /// answer has gone back to the last one the server took, and the page
  /// says so. Otherwise true: it saved, or a later pick decides.
  Future<bool> pick(RsvpResponse response) async {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null) return false;
    final events = ref.read(eventsRepositoryProvider);
    final groupId = ref.read(currentGroupIdProvider);
    // The save and what follows it finish, even if the page goes.
    final stay = ref.keepAlive();
    try {
      if (_saving == 0) _held = _shown;
      _saving++;
      final turn = ++_turn;
      state = PickedAnswer(response);
      final saving = _queue.then((_) => _send(events, personId, response));
      _queue = saving.then<void>((_) {}, onError: (Object _) {});
      var saved = false;
      try {
        saved = await saving;
      } finally {
        _saving--;
      }
      if (saved) {
        _held = response;
        _savedSince = true;
        if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
      }
      final latest = turn == _turn;
      if (latest && !saved) state = PickedAnswer(_held);
      if (_saving == 0 && _savedSince) {
        _savedSince = false;
        ref.invalidate(eventDetailProvider(eventId));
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
      // Out of reach, refused or given up on: TimeoutException is one too.
      return false;
    }
  }
}
