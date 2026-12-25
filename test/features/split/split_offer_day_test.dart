// The day an offer's event was on (money-1): its own day where it was,
// whatever zone the phone is in. An event on Sunday in New York reads
// Sunday on a phone in Chicago, not Saturday (found on the simulator,
// Dec 14, 2026).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/split/split_offer_words.dart';

import '../../support/fake_time_zone.dart';

/// Monday, Dec 14, 2026: the day after the events here.
const monday = CalendarDay(2026, 12, 14);
const sunday = CalendarDay(2026, 12, 13);

/// The end of an event on Sunday in a zone [hours] from UTC: the midnight
/// starting Monday there.
DateTime endsIn(int hours) =>
    FakeTimeZone(Duration(hours: hours)).momentAt(monday);

void main() {
  test('an event in the phone\'s zone is on the day before its end', () {
    expect(splitOfferDay(endsIn(-6), FakeTimeZone.central), sunday);
  });

  test('an event east of the phone is on its own day', () {
    expect(splitOfferDay(endsIn(-5), FakeTimeZone.central), sunday);
    expect(splitOfferDay(endsIn(9), FakeTimeZone.central), sunday);
  });

  test('an event west of the phone is on its own day', () {
    expect(splitOfferDay(endsIn(-8), FakeTimeZone.eastern), sunday);
    expect(splitOfferDay(endsIn(-10), FakeTimeZone.eastern), sunday);
  });

  test('from 11 hours behind UTC to 12 ahead, on a phone in Central', () {
    for (var hours = -11; hours <= 12; hours++) {
      expect(
        splitOfferDay(endsIn(hours), FakeTimeZone.central),
        sunday,
        reason: 'UTC$hours',
      );
    }
  });
}
