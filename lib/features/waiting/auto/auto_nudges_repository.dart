import 'auto_nudges.dart';

/// One event's automatic nudges, read and set by its host. Only this
/// knows the table and the server function behind them.
abstract interface class AutoNudgesRepository {
  /// What [eventId] asks about by itself, and how often at most. Throws
  /// when the server can't be reached or the event can't be read.
  Future<AutoNudges> read(String eventId);

  /// Sets [eventId]'s automatic nudges to [nudges]. Only the host sets
  /// them, and not for a cancelled event or a date poll. Throws when the
  /// server refuses or can't be reached.
  Future<void> save(String eventId, AutoNudges nudges);
}
