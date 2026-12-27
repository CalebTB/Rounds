// How search words a day and a message's time, on a clock at noon on
// Saturday, Nov 28, 2026, in Central.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/phone_today.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/search/search_results.dart';
import 'package:rounds/features/search/search_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';
import 'search_test_kit.dart' show centralAt;

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  const zone = FakeTimeZone.central;
  const saturday = CalendarDay(2026, 11, 28);
  final today = PhoneToday.of(FakeClock(centralAt(saturday, 12)), zone);

  String when(DateTime at, {bool twentyFourHour = false}) => strings
      .searchMessageWhen(at, zone, today, twentyFourHour: twentyFourHour);

  test(
    'a message says its time today, its weekday this week, then its day',
    () {
      expect(when(centralAt(saturday, 12, 22)), '12:22 PM');
      expect(when(centralAt(saturday, 9)), '9:00 AM');
      expect(when(centralAt(saturday, 12, 22), twentyFourHour: true), '12:22');
      expect(when(centralAt(const CalendarDay(2026, 11, 27), 23)), 'Friday');
      expect(when(centralAt(const CalendarDay(2026, 11, 24), 8)), 'Tuesday');
      expect(when(centralAt(const CalendarDay(2026, 11, 22), 8)), 'Sunday');
      // A week ago is a Saturday too: its day, so it isn't taken for today.
      expect(when(centralAt(const CalendarDay(2026, 11, 21), 8)), 'Nov 21');
      expect(when(centralAt(const CalendarDay(2026, 7, 19), 8)), 'Jul 19');
      expect(
        when(centralAt(const CalendarDay(2025, 7, 19), 8)),
        'Jul 19, 2025',
      );
    },
  );

  test('an event says its day, with the year only for an earlier year', () {
    FoundEvent event(EventStart? start, {String? place}) => FoundEvent(
      id: 'e',
      title: 'Lake day',
      status: start == null ? EventStatus.polling : EventStatus.scheduled,
      start: start,
      placeName: place,
    );
    String? line(FoundEvent found) =>
        strings.searchEventLine(found, zone, today);

    expect(
      line(event(StartsOn(const CalendarDay(2026, 7, 18)), place: 'Pine Lake')),
      'Sat, Jul 18 · Pine Lake',
    );
    expect(
      line(event(StartsAt(centralAt(const CalendarDay(2027, 1, 1), 9)))),
      'Fri, Jan 1',
    );
    expect(
      line(event(StartsOn(const CalendarDay(2025, 7, 19)))),
      'Sat, Jul 19, 2025',
    );
    // A date poll has no day yet.
    expect(
      line(event(null, place: 'Pine Lake')),
      '${strings.pollPickingChip} · Pine Lake',
    );
  });

  test('a place’s latest event says its day, its time and how many more', () {
    String? line(EventStart? start, int count) => strings.searchPlaceLatestLine(
      start,
      zone,
      today,
      eventCount: count,
      twentyFourHour: false,
    );

    expect(
      line(StartsAt(centralAt(const CalendarDay(2027, 1, 1), 9)), 2),
      'Fri, Jan 1 · 9 AM · 1 more event here',
    );
    expect(
      line(StartsOn(const CalendarDay(2026, 7, 18)), 4),
      'Sat, Jul 18 · 3 more events here',
    );
    expect(line(StartsOn(const CalendarDay(2026, 7, 18)), 1), 'Sat, Jul 18');
    expect(line(null, 1), isNull);
  });
}
