import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/setup/setup_gate.dart';
import '../../core/theme/theme.dart';
import '../events/events_failure.dart';
import '../events/events_providers.dart';
import 'poll_providers.dart';

/// Where the host's pick of a poll's day stands on this phone.
@immutable
class PollPick {
  const PollPick({this.sending, this.picked = false});

  /// The day being picked, by its option id, while it is sent and until
  /// the page shows the event: every Pick rests meanwhile.
  final String? sending;

  /// Whether the pick landed while this page showed: the page then plays
  /// Motion 22 · Poll becomes the event in place, rather than the plain
  /// crossfade a friend's phone gets.
  final bool picked;

  @override
  bool operator ==(Object other) =>
      other is PollPick && other.sending == sending && other.picked == picked;

  @override
  int get hashCode => Object.hash(sending, picked);
}

/// How a pick ended.
sealed class PickOutcome {
  const PickOutcome();
}

/// The day is set.
final class PickLanded extends PickOutcome {
  const PickLanded();
}

/// Not set, for [problem].
final class PickRefused extends PickOutcome {
  const PickRefused(this.problem);

  final EventsProblem problem;
}

/// Nothing was sent: a pick was already on its way, or done.
final class PickSkipped extends PickOutcome {
  const PickSkipped();
}

/// The host's pick on one poll, by the event's id.
final pollPickProvider = NotifierProvider.autoDispose
    .family<PollPickController, PollPick, String>(PollPickController.new);

/// Sends the host's pick of [eventId]'s day (`PollsRepository.pick`):
/// once it lands the event and the group's upcoming events are read
/// again, and the page turns into the event. A second pick while one is
/// sending sends nothing.
class PollPickController extends Notifier<PollPick> {
  PollPickController(this.eventId);

  final String eventId;

  @override
  PollPick build() => const PollPick();

  /// Picks [optionId], giving up after `LoadingTiming.giveUpAfter`.
  Future<PickOutcome> pick(String optionId) async {
    if (state.sending != null || state.picked) return const PickSkipped();
    final polls = ref.read(pollsRepositoryProvider);
    final groupId = ref.read(currentGroupIdProvider);
    final stay = ref.keepAlive();
    state = PollPick(sending: optionId);
    try {
      await polls.pick(eventId, optionId).timeout(LoadingTiming.giveUpAfter);
      if (!ref.mounted) return const PickLanded();
      state = PollPick(sending: optionId, picked: true);
      if (groupId != null) ref.invalidate(upcomingEventsProvider(groupId));
      ref.invalidate(eventDetailProvider(eventId));
      // Motion 22 plays on the read that follows the pick. If that read
      // fails, the page stays the poll until a later read, which then
      // swaps with the plain crossfade, as on a friend's phone, rather
      // than playing the pick's motion long after the sheet closed.
      try {
        await ref.read(eventDetailProvider(eventId).future);
      } on Object {
        if (ref.mounted) state = const PollPick();
      }
      return const PickLanded();
    } on EventsFailure catch (failure) {
      if (ref.mounted) state = const PollPick();
      return PickRefused(failure.problem);
    } on Exception {
      // Out of reach or given up on: TimeoutException is one too.
      if (ref.mounted) state = const PollPick();
      return const PickRefused(EventsProblem.unreachable);
    } finally {
      stay.close();
    }
  }
}
