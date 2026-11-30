// What "upcoming" means (decision 9): an event stays until its day is over
// on your phone, and the list runs in the order events happen there, an
// all-day event before the timed ones on its day.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_today.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_order.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';

const _today = CalendarDay(2026, 11, 28);
const _yesterday = CalendarDay(2026, 11, 27);

/// Noon on Nov 28 in Central.
final _noonCentral = FakeTimeZone.central.momentAt(
  _today,
  const ClockTime(12, 0),
);

PhoneToday _todayIn(FakeTimeZone zone) =>
    PhoneToday.of(FakeClock(_noonCentral), zone);

StartsAt _central(CalendarDay day, int hour, [int minute = 0]) =>
    StartsAt(FakeTimeZone.central.momentAt(day, ClockTime(hour, minute)));

Event _event(String id, EventStart start, {DateTime? createdAt}) => Event(
  id: id,
  groupId: 'group-1',
  creatorId: 'sam',
  title: id,
  start: start,
  // Not read here: only past events read it.
  endsAt: DateTime.utc(2027),
  secretSanta: false,
  createdAt: createdAt ?? DateTime.utc(2026, 11, 1),
);

void main() {
  group('upcoming on a phone in Central at noon', () {
    final today = _todayIn(FakeTimeZone.central);

    test('an event earlier today still is', () {
      expect(_central(_today, 8).isUpcoming(today), isTrue);
      expect(_central(_today, 0).isUpcoming(today), isTrue);
    });

    test('yesterday\'s isn\'t, even a minute before midnight', () {
      expect(_central(_yesterday, 23, 59).isUpcoming(today), isFalse);
    });

    test('an all-day event today is, and yesterday\'s isn\'t', () {
      expect(const StartsOn(_today).isUpcoming(today), isTrue);
      expect(const StartsOn(_yesterday).isUpcoming(today), isFalse);
    });

    test('later ones are', () {
      expect(_central(_today, 20).isUpcoming(today), isTrue);
      expect(
        const StartsOn(CalendarDay(2026, 12, 5)).isUpcoming(today),
        isTrue,
      );
    });
  });

  test('the same moment can be over in one zone and not in another', () {
    // 11:30 PM Central last night is 12:30 AM today in Eastern.
    final lateLastNight = _central(_yesterday, 23, 30);
    expect(lateLastNight.isUpcoming(_todayIn(FakeTimeZone.central)), isFalse);
    expect(lateLastNight.isUpcoming(_todayIn(FakeTimeZone.eastern)), isTrue);
  });

  group('the order on this phone', () {
    test('by day, an all-day event first on its day, then by time', () {
      final events = [
        _event('swap at 8 PM', _central(const CalendarDay(2026, 12, 5), 20)),
        _event('today at 6 PM', _central(_today, 18)),
        _event('all day Dec 5', const StartsOn(CalendarDay(2026, 12, 5))),
        _event('swap at 9 AM', _central(const CalendarDay(2026, 12, 5), 9)),
        _event('all day today', const StartsOn(_today)),
        _event('earlier today', _central(_today, 8)),
      ]..sort(phoneOrder(FakeTimeZone.central));

      expect(events.map((event) => event.id), [
        'all day today',
        'earlier today',
        'today at 6 PM',
        'all day Dec 5',
        'swap at 9 AM',
        'swap at 8 PM',
      ]);
    });

    test('a late event moves to the next day on a phone where it is past '
        'midnight', () {
      final events = [
        _event('all day Dec 6', const StartsOn(CalendarDay(2026, 12, 6))),
        _event(
          '11:30 PM Dec 5',
          _central(const CalendarDay(2026, 12, 5), 23, 30),
        ),
      ];

      expect(
        ([...events]..sort(phoneOrder(FakeTimeZone.central))).map((e) => e.id),
        ['11:30 PM Dec 5', 'all day Dec 6'],
      );
      // In Eastern it is 12:30 AM on Dec 6, after the all-day event.
      expect(
        ([...events]..sort(phoneOrder(FakeTimeZone.eastern))).map((e) => e.id),
        ['all day Dec 6', '11:30 PM Dec 5'],
      );
    });

    test('ties go by when they were made, then by id', () {
      final events = [
        _event(
          'b',
          const StartsOn(_today),
          createdAt: DateTime.utc(2026, 11, 2),
        ),
        _event(
          'c',
          const StartsOn(_today),
          createdAt: DateTime.utc(2026, 11, 1),
        ),
        _event(
          'a',
          const StartsOn(_today),
          createdAt: DateTime.utc(2026, 11, 2),
        ),
      ]..sort(phoneOrder(FakeTimeZone.central));
      expect(events.map((event) => event.id), ['c', 'a', 'b']);
    });
  });
}
