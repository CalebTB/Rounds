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
/// [response], null included, which is no answer, and the [guests] it
/// brings, 0 for any answer but going.
@immutable
class PickedAnswer {
  const PickedAnswer(this.response, {this.guests = 0});

  final RsvpResponse? response;
  final int guests;

  @override
  bool operator ==(Object other) =>
      other is PickedAnswer &&
      other.response == response &&
      other.guests == guests;

  @override
  int get hashCode => Object.hash(response, guests);

  @override
  String toString() => 'PickedAnswer(${response?.name}, +$guests)';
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

/// Picks and saves the signed-in person's answer to [eventId], and the
/// guests they bring while going (`EventsRepository.answer`).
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
  PickedAnswer? _held;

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

  /// The answer the page shows now, with its guests.
  PickedAnswer get _shown {
    final picked = state;
    if (picked != null) return picked;
    final personId = ref.read(currentPersonProvider)?.id;
    final detail = ref.read(eventDetailProvider(eventId)).value;
    final response = detail?.answerOf(personId);
    return PickedAnswer(
      response,
      guests: response == RsvpResponse.going ? detail!.guestsOf(personId) : 0,
    );
  }

  /// Shows [response] as the signed-in person's answer at once, and saves
  /// it behind. Going again keeps the guests; anything else has none.
  ///
  /// Returns false when it didn't save and it is the latest pick: the
  /// answer has gone back to the last one the server took, and the page
  /// says so. Otherwise true: it saved, or a later pick decides.
  Future<bool> pick(RsvpResponse response) {
    final was = _shown;
    final keeps = response == RsvpResponse.going && was.response == response;
    return _save(
      PickedAnswer(response, guests: keeps ? was.guests : 0),
      sendGuests: false,
    );
  }

  /// Shows [guests] as the guests the signed-in person brings, going, at
  /// once, and saves them behind with the answer, as [pick] does.
  Future<bool> bring(int guests) =>
      _save(PickedAnswer(RsvpResponse.going, guests: guests), sendGuests: true);

  Future<bool> _save(PickedAnswer answer, {required bool sendGuests}) async {
    final response = answer.response;
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null || response == null) return false;
    final events = ref.read(eventsRepositoryProvider);
    final groupId = ref.read(currentGroupIdProvider);
    // The save and what follows it finish, even if the page goes.
    final stay = ref.keepAlive();
    try {
      if (_saving == 0) _held = _shown;
      _saving++;
      final turn = ++_turn;
      state = answer;
      final saving = _queue.then(
        (_) => _send(
          events,
          personId,
          response,
          sendGuests ? answer.guests : null,
        ),
      );
      _queue = saving.then<void>((_) {}, onError: (Object _) {});
      var saved = false;
      try {
        saved = await saving;
      } finally {
        _saving--;
      }
      if (saved) {
        _held = answer;
        _savedSince = true;
        if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
      }
      final latest = turn == _turn;
      if (latest && !saved) state = _held;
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
    int? guests,
  ) async {
    try {
      await events
          .answer(
            eventId,
            personId: personId,
            response: response,
            guests: guests,
          )
          .timeout(LoadingTiming.giveUpAfter);
      return true;
    } on Exception {
      // Out of reach, refused or given up on: TimeoutException is one too.
      return false;
    }
  }
}
