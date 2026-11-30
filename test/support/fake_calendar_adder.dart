import 'package:rounds/core/calendar/calendar_adder.dart';
import 'package:rounds/core/calendar/calendar_entry.dart';

/// The phone's add-event screen in a test: it records each entry it was
/// opened with, and opens unless [opens] is false.
class FakeCalendarAdder implements CalendarAdder {
  bool opens = true;
  final added = <CalendarEntry>[];

  @override
  Future<bool> add(CalendarEntry entry) async {
    added.add(entry);
    return opens;
  }
}
