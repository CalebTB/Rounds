import 'package:add_2_calendar/add_2_calendar.dart' as plugin;

import 'calendar_adder.dart';
import 'calendar_entry.dart';

/// The phone's own add-event screen through `add_2_calendar` (approved,
/// decision 10): Calendar's own editor on iPhone, and on Android the
/// calendar app's, through its insert intent.
///
/// iPhone before iOS 17 asks for calendar access first, in its own prompt,
/// with Info.plist's `NSCalendarsUsageDescription`. Android needs the
/// insert intent's query in the manifest to find a calendar app.
class PhoneCalendarAdder implements CalendarAdder {
  const PhoneCalendarAdder({this.addToCalendar = _add});

  /// What opens the phone's screen; a test passes its own.
  final Future<bool> Function(plugin.Event event) addToCalendar;

  static Future<bool> _add(plugin.Event event) =>
      plugin.Add2Calendar.addEvent2Cal(event);

  @override
  Future<bool> add(CalendarEntry entry) async {
    try {
      return await addToCalendar(
        plugin.Event(
          title: entry.title,
          description: entry.note,
          location: entry.location,
          startDate: entry.start,
          endDate: entry.end,
          allDay: entry.allDay,
        ),
      );
    } on Exception {
      return false;
    }
  }
}
