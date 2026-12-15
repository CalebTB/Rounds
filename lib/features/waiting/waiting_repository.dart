import 'event_waiting.dart';
import 'waiting_ask.dart';

/// What a Nudge all did: how many people it nudged, and when it comes
/// back, null when nothing new went because everyone had their nudges
/// already.
typedef NudgeAllSent = ({int nudged, DateTime? backAt});

/// The host's Who hasn't and Nudge all (nudges-1). Only this knows the
/// server functions behind them.
///
/// Every method throws a `WaitingFailure` (`waiting_failure.dart`), read
/// from the server's code alone.
abstract interface class WaitingRepository {
  /// Who [eventId]'s host is waiting on. Only the host reads it.
  ///
  /// Throws notFound (not the host included), refused or unreachable.
  Future<EventWaiting> read(String eventId);

  /// Nudges everyone [eventId] is waiting on, one push each covering
  /// every list they are on; with [asks], only about those lists. Once in
  /// 24 hours per host and event, whatever was asked.
  ///
  /// Throws tooSoon (with when it comes back), nothingToNudge, notFound,
  /// refused or unreachable.
  Future<NudgeAllSent> nudgeAll(String eventId, {Set<WaitingAsk>? asks});
}
