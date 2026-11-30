import 'calendar_entry.dart';

/// The phone's own add-event screen (decision 10): it opens filled in with
/// an entry, and the person saves it to whichever calendar they like, or
/// cancels.
///
/// Features add to the calendar through this and never through a package,
/// so a test puts a fake in its place and reads what would have been
/// added.
abstract interface class CalendarAdder {
  /// Opens the phone's add-event screen filled in with [entry]. False when
  /// it couldn't open: no calendar app, or calendar access turned off.
  Future<bool> add(CalendarEntry entry);
}
