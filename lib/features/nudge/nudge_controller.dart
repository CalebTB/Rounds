import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'nudge_failure.dart';
import 'nudge_providers.dart';

/// The nudges a screen sent about one [NudgeTopic] while it showed: those
/// still on their way, and those that landed, by the person's id.
@immutable
class NudgeSends {
  const NudgeSends({this.sending = const {}, this.sent = const {}});

  final Set<String> sending;
  final Set<String> sent;

  @override
  bool operator ==(Object other) =>
      other is NudgeSends &&
      setEquals(other.sending, sending) &&
      setEquals(other.sent, sent);

  @override
  int get hashCode => Object.hash(
    Object.hashAllUnordered(sending),
    Object.hashAllUnordered(sent),
  );
}

/// The nudges sent about one [NudgeTopic], by the topic.
final nudgeSendsProvider = NotifierProvider.autoDispose
    .family<NudgeController, NudgeSends, NudgeTopic>(NudgeController.new);

/// Sends the host's nudges about [topic], one tap each
/// (`NudgeRepository.send`), and keeps who is on their way and who landed.
class NudgeController extends Notifier<NudgeSends> {
  NudgeController(this.topic);

  final NudgeTopic topic;

  @override
  NudgeSends build() => const NudgeSends();

  /// Nudges [personId]. Returns null once it landed, or the problem.
  ///
  /// Landed, or refused because they had one in the last day (tooSoon),
  /// their Nudge shows "Nudged". Any other problem puts it back.
  Future<NudgeProblem?> send(String personId) async {
    if (state.sending.contains(personId) || state.sent.contains(personId)) {
      return null;
    }
    state = NudgeSends(sending: {...state.sending, personId}, sent: state.sent);
    NudgeProblem? problem;
    try {
      await ref
          .read(nudgeRepositoryProvider)
          .send(topic.$1, personId, topic.$2);
    } on NudgeFailure catch (failure) {
      problem = failure.problem;
    }
    if (!ref.mounted) return problem;
    final done = problem == null || problem == NudgeProblem.tooSoon;
    state = NudgeSends(
      sending: {...state.sending}..remove(personId),
      sent: done ? {...state.sent, personId} : state.sent,
    );
    return problem;
  }
}
