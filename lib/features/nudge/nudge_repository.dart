import 'nudge_kind.dart';

/// The host's nudges: sending one, and who they nudged lately. Only this
/// knows the table and the server function behind them.
///
/// Every method throws a `NudgeFailure` (`nudge_failure.dart`), read from
/// the server's code alone.
abstract interface class NudgeRepository {
  /// Nudges [personId] about [eventId]: a push and a row in their bell's
  /// list. Only the event's host, while an active member of its group,
  /// nudges, and only someone who hasn't answered; the same person, kind
  /// and event once in 24 hours.
  ///
  /// Throws tooSoon, nothingToNudge, cancelled, notFound (not the host
  /// included), off and alreadyDrawn (Secret Santa), refused or
  /// unreachable.
  Future<void> send(String eventId, String personId, NudgeKind kind);

  /// The people the signed-in person nudged about [eventId], of [kind], in
  /// the last 24 hours, by their ids: whose Nudge shows as done.
  ///
  /// Throws refused or unreachable.
  Future<Set<String>> nudgedRecently(String eventId, NudgeKind kind);
}
