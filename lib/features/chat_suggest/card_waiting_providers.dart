import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/clock/clock_provider.dart';
import '../../core/state/no_retry.dart';
import '../../core/theme/theme.dart';
import '../nudge/nudge_failure.dart';
import 'card_waiting.dart';
import 'card_waiting_repository.dart';
import 'supabase_card_waiting_repository.dart';

/// What the host's row on a chat card reads and nudges through.
final cardWaitingRepositoryProvider = Provider<CardWaitingRepository>(
  (ref) => SupabaseCardWaitingRepository(Supabase.instance.client),
);

/// One card's read: the event's id, and how many answered of how many
/// asked, as the card counts them. A change to either, as when a friend
/// answers, reads the list again.
typedef CardWaitingKey = (String eventId, int answered, int asked);

/// Who an event is still waiting on for an answer, by [CardWaitingKey].
/// Read only for the host, only while the card says someone hasn't
/// answered. A failed read shows no row: the server still keeps Nudge to
/// once a day.
final cardWaitingProvider = FutureProvider.autoDispose
    .family<CardWaiting, CardWaitingKey>(
      (ref, key) => ref.watch(cardWaitingRepositoryProvider).waiting(key.$1),
      retry: noAutomaticRetry,
    );

/// Where the row's Nudge stands on this phone: on its way, or sent and
/// back at [backAt].
@immutable
class CardNudge {
  const CardNudge({this.sending = false, this.sent = false, this.backAt});

  final bool sending;

  /// Sent from here, or refused because it was already sent today.
  final bool sent;

  /// When it comes back, once [sent]; null if the server didn't say.
  final DateTime? backAt;

  @override
  bool operator ==(Object other) =>
      other is CardNudge &&
      other.sending == sending &&
      other.sent == sent &&
      other.backAt == backAt;

  @override
  int get hashCode => Object.hash(sending, sent, backAt);
}

/// The row's Nudge, by the event's id.
final cardNudgeProvider = NotifierProvider.autoDispose
    .family<CardNudgeController, CardNudge, String>(CardNudgeController.new);

/// Sends the host's answer nudges from an event's chat card, once.
class CardNudgeController extends Notifier<CardNudge> {
  CardNudgeController(this.eventId);

  final String eventId;

  @override
  CardNudge build() => const CardNudge();

  /// Nudges everyone who hasn't answered. Returns null once sent, or the
  /// problem.
  ///
  /// Sent, or refused because the host already nudged today (from here or
  /// from Who hasn't), the row reads "Nudged today" and says when it comes
  /// back. Any other problem leaves Nudge ready.
  Future<NudgeProblem?> nudge() async {
    if (state.sending || state.sent) return null;
    state = const CardNudge(sending: true);
    DateTime? backAt;
    NudgeProblem? problem;
    try {
      backAt = await ref
          .read(cardWaitingRepositoryProvider)
          .nudgeAnswers(eventId);
      // Nothing new went: each of them had an answer nudge in the last day.
      backAt ??= ref.read(clockProvider).now().add(NudgeTiming.onceIn);
    } on NudgeAllTooSoon catch (failure) {
      problem = failure.problem;
      backAt = failure.backAt;
    } on NudgeFailure catch (failure) {
      problem = failure.problem;
    }
    if (!ref.mounted) return problem;
    final sent = problem == null || problem == NudgeProblem.tooSoon;
    state = CardNudge(sent: sent, backAt: sent ? backAt : null);
    return problem;
  }
}
