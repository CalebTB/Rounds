import '../nudge/nudge_failure.dart';
import 'card_waiting.dart';

/// What the host's "haven't answered" row on a chat card reads and sends
/// through (Chat piece 6, Part B): nudges-1's `event_waiting` and
/// `nudge_all`, asking for answers only. Only this knows the server
/// functions behind them.
///
/// Every method throws a [NudgeFailure], read from the server's code
/// alone.
abstract interface class CardWaitingRepository {
  /// Who [eventId] is still waiting on for an answer, and when the host's
  /// Nudge comes back. Only the host reads it; anyone else gets notFound.
  ///
  /// Throws notFound, refused or unreachable.
  Future<CardWaiting> waiting(String eventId);

  /// One answer nudge to each person who hasn't answered [eventId]
  /// (`nudge_all(event_id, asks => {answer})`). Returns when Nudge comes
  /// back, or null when nothing new was sent because each of them already
  /// had one in the last 24 hours.
  ///
  /// Inside 24 hours of the host's last Nudge all on the event, from here
  /// or from Who hasn't, throws a [NudgeAllTooSoon] with when it comes
  /// back. Also throws nothingToNudge, cancelled, notFound, refused or
  /// unreachable.
  Future<DateTime?> nudgeAnswers(String eventId);
}

/// The host already pressed Nudge all on this event in the last 24 hours
/// (RD016). The server says when it comes back, in the error's detail.
class NudgeAllTooSoon extends NudgeFailure {
  const NudgeAllTooSoon(this.backAt) : super(NudgeProblem.tooSoon);

  /// When Nudge all comes back, or null if the server didn't say.
  final DateTime? backAt;

  @override
  String toString() => 'NudgeAllTooSoon($backAt)';
}
