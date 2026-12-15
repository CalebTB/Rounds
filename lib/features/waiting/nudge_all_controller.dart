import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'waiting_failure.dart';
import 'waiting_providers.dart';
import 'waiting_repository.dart';

/// One event's Nudge all while Who hasn't shows: whether it is on its way,
/// and what the one that landed did.
@immutable
class NudgeAllState {
  const NudgeAllState({this.sending = false, this.sent});

  final bool sending;

  /// The Nudge all that landed while the screen showed, for Motion 32 and
  /// "4 people got one push each"; null before one did.
  final NudgeAllSent? sent;

  @override
  bool operator ==(Object other) =>
      other is NudgeAllState && other.sending == sending && other.sent == sent;

  @override
  int get hashCode => Object.hash(sending, sent);
}

/// The host's Nudge all on one event, by its id.
final nudgeAllProvider = NotifierProvider.autoDispose
    .family<NudgeAllController, NudgeAllState, String>(NudgeAllController.new);

/// Sends the host's Nudge all on [eventId] (`WaitingRepository.nudgeAll`),
/// and reads Who hasn't again once it lands or is refused.
class NudgeAllController extends Notifier<NudgeAllState> {
  NudgeAllController(this.eventId);

  final String eventId;

  @override
  NudgeAllState build() => const NudgeAllState();

  /// Nudges everyone waiting. Returns null once it landed, or the failure.
  /// A second press while one is on its way, or after one landed, does
  /// nothing.
  Future<WaitingFailure?> send() async {
    if (state.sending || state.sent != null) return null;
    state = const NudgeAllState(sending: true);
    WaitingFailure? failure;
    NudgeAllSent? sent;
    try {
      sent = await ref.read(waitingRepositoryProvider).nudgeAll(eventId);
    } on WaitingFailure catch (error) {
      failure = error;
    }
    if (!ref.mounted) return failure;
    state = NudgeAllState(sent: sent);
    // Who hasn't reads when Nudge all comes back, and who was nudged; a
    // refusal means it is out of date.
    if (failure?.problem != WaitingProblem.unreachable) {
      ref.invalidate(eventWaitingProvider(eventId));
    }
    return failure;
  }
}
