// The phone's own add-event screen through add_2_calendar (decision 10):
// the entry's fields reach the plugin's event, and a failure says it
// didn't open.
import 'package:add_2_calendar/add_2_calendar.dart' as plugin;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/calendar/calendar_entry.dart';
import 'package:rounds/core/calendar/phone_calendar_adder.dart';

final entry = CalendarEntry(
  title: 'Friendsgiving',
  start: DateTime.utc(2026, 11, 28, 23),
  end: DateTime.utc(2026, 11, 29, 2),
  location: 'Jordan’s place, 214 Maple Street, Springfield',
  note: 'Doors at 5, food around 6.',
);

void main() {
  test('fills in the title, start, end, all day, location and note', () async {
    plugin.Event? sent;
    final adder = PhoneCalendarAdder(
      addToCalendar: (event) async {
        sent = event;
        return true;
      },
    );
    expect(await adder.add(entry), isTrue);
    expect(sent!.title, 'Friendsgiving');
    expect(sent!.startDate, entry.start);
    expect(sent!.endDate, entry.end);
    expect(sent!.allDay, isFalse);
    expect(sent!.location, entry.location);
    expect(sent!.description, entry.note);
  });

  test(
    'the phone refusing, or the plugin failing, says it didn\'t open',
    () async {
      final refuses = PhoneCalendarAdder(addToCalendar: (_) async => false);
      final fails = PhoneCalendarAdder(
        addToCalendar: (_) async => throw PlatformException(code: 'denied'),
      );
      expect(await refuses.add(entry), isFalse);
      expect(await fails.add(entry), isFalse);
    },
  );
}
