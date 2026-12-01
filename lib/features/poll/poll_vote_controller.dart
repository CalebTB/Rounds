import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import 'poll_providers.dart';
import 'polls_repository.dart';

/// The signed-in person's votes on one poll that its page shows in place
/// of the saved ones, by the event's id, then by the day's option id: the
/// ones just tapped, while they save (Motion 5, "It moves the moment you
/// tap and saves behind it"), or one put back after a save failed. Empty
/// while the page shows what `eventDetailProvider` holds.
final pollVotesProvider = NotifierProvider.autoDispose
    .family<PollVoteController, Map<String, bool>, String>(
      PollVoteController.new,
    );

/// Saves the signed-in person's Can and Can't on [eventId]'s days, one tap
/// each (`PollsRepository.vote`; set 4's build notes, "Each tap saves at
/// once and can be changed until the host picks").
///
/// A tap shows at once and saves behind, each after the one before it, so
/// the last tap on a day is the last saved. Once every save has landed
/// the poll is read again, and the group's upcoming events too, whose
/// cards say whether you have voted. A save that fails, or runs past
/// `LoadingTiming.giveUpAfter`, puts that day back to what the server
/// last took.
class PollVoteController extends Notifier<Map<String, bool>> {
  PollVoteController(this.eventId);

  final String eventId;

  Future<void> _queue = Future.value();

  /// Saves still on their way, by day, and the latest tap's number.
  final _saving = <String, int>{};
  final _turns = <String, int>{};

  /// The vote the server holds on each day tapped, as far as this page
  /// knows: what to put back when a save fails.
  final _held = <String, bool?>{};

  bool _savedSince = false;

  @override
  Map<String, bool> build() {
    // A fresh read, after the saves or a pull down: show what it holds,
    // unless a tap is still saving.
    ref.listen(eventDetailProvider(eventId), (_, next) {
      if (next.isLoading || next.hasError || !next.hasValue) return;
      if (_saving.values.every((count) => count == 0)) state = const {};
    });
    return const {};
  }

  /// The vote showing now on [optionId].
  bool? _shownOn(String optionId, String personId) {
    final picked = state[optionId];
    if (picked != null || state.containsKey(optionId)) return picked;
    return ref
        .read(eventDetailProvider(eventId))
        .value
        ?.poll
        ?.voteOf(optionId, personId);
  }

  /// Shows [available] as the signed-in person's vote on [optionId] at
  /// once, and saves it behind.
  ///
  /// Returns null once it saved, or a later tap on the day decides;
  /// otherwise the problem, the day put back as it was.
  Future<EventsProblem?> vote(
    String optionId, {
    required bool available,
  }) async {
    final personId = ref.read(currentPersonProvider)?.id;
    if (personId == null) return EventsProblem.notFound;
    final polls = ref.read(pollsRepositoryProvider);
    final groupId = ref.read(currentGroupIdProvider);
    // The save and what follows it finish, even if the page goes.
    final stay = ref.keepAlive();
    try {
      if ((_saving[optionId] ?? 0) == 0) {
        _held[optionId] = _shownOn(optionId, personId);
      }
      _saving[optionId] = (_saving[optionId] ?? 0) + 1;
      final turn = _turns[optionId] = (_turns[optionId] ?? 0) + 1;
      state = {...state, optionId: available};
      final saving = _queue.then((_) => _send(polls, optionId, available));
      _queue = saving.then<void>((_) {}, onError: (Object _) {});
      EventsProblem? problem;
      try {
        problem = await saving;
      } finally {
        _saving[optionId] = _saving[optionId]! - 1;
      }
      if (problem == null) {
        _held[optionId] = available;
        _savedSince = true;
      }
      final latest = turn == _turns[optionId];
      if (latest && problem != null) _putBack(optionId);
      if (_saving.values.every((count) => count == 0) && _savedSince) {
        _savedSince = false;
        if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
        ref.invalidate(eventDetailProvider(eventId));
      }
      return latest ? problem : null;
    } finally {
      stay.close();
    }
  }

  /// [optionId] back to the vote the server last took.
  void _putBack(String optionId) {
    final held = _held[optionId];
    final next = {...state};
    if (held == null) {
      next.remove(optionId);
    } else {
      next[optionId] = held;
    }
    state = next;
  }

  Future<EventsProblem?> _send(
    PollsRepository polls,
    String optionId,
    bool available,
  ) async {
    try {
      await polls
          .vote(optionId, available: available)
          .timeout(LoadingTiming.giveUpAfter);
      return null;
    } on EventsFailure catch (failure) {
      return failure.problem;
    } on TimeoutException {
      return EventsProblem.unreachable;
    } on Exception {
      return EventsProblem.unreachable;
    }
  }
}
