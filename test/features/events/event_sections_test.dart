// The Events tab's headings (MvpEvents): This week runs from today to the
// end of the calendar week, which starts where the phone's region starts
// it; after it each month has its own heading.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_sections.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/event_summary.dart';

import '../../support/fake_time_zone.dart';

/// Saturday, Nov 28, 2026: the last day of a US week, the next to last of a
/// UK one.
const _saturday = CalendarDay(2026, 11, 28);

EventSummary _on(CalendarDay day, {String? id, ClockTime? at}) => EventSummary(
  event: Event(
    id: id ?? day.isoDate,
    groupId: 'group-1',
    creatorId: 'sam',
    title: id ?? day.isoDate,
    start: at == null
        ? StartsOn(day)
        : StartsAt(FakeTimeZone.central.momentAt(day, at)),
    // Not read here: only past events read it.
    endsAt: DateTime.utc(2027),
    secretSanta: false,
    createdAt: DateTime.utc(2026, 11, 1),
  ),
  myAnswer: null,
  goingCount: 0,
  maybeCount: 0,
  noCount: 0,
  goingIds: const [],
);

/// Each heading with its events' ids: "this week: a, b".
List<String> _sections(
  List<EventSummary> events, {
  CalendarDay today = _saturday,
  int firstWeekday = DateTime.sunday,
}) => [
  for (final section in eventSections(
    events,
    today: today,
    zone: FakeTimeZone.central,
    firstWeekday: firstWeekday,
  ))
    '${section.month?.isoDate ?? 'this week'}: '
        '${[for (final s in section.events) s.event.id].join(', ')}',
];

void main() {
  test('the board: today Saturday Nov 28, Friendsgiving that day is this '
      'week; Thursday Dec 3 and the rest are under December', () {
    expect(
      _sections([
        _on(_saturday, id: 'Friendsgiving', at: const ClockTime(17, 0)),
        _on(const CalendarDay(2026, 12, 3), id: 'Pizza'),
        _on(const CalendarDay(2026, 12, 12), id: 'Holiday party'),
        _on(const CalendarDay(2026, 12, 19), id: 'Swap'),
      ]),
      ['this week: Friendsgiving', '2026-12-01: Pizza, Holiday party, Swap'],
    );
  });

  test('on a US phone the week ends on Saturday: Sunday is next week, '
      'under its month', () {
    expect(_sections([_on(_saturday), _on(const CalendarDay(2026, 11, 29))]), [
      'this week: 2026-11-28',
      '2026-11-01: 2026-11-29',
    ]);
  });

  test('on a UK phone the week ends on Sunday: Sunday is this week too, and '
      'Monday is next', () {
    expect(
      _sections([
        _on(_saturday),
        _on(const CalendarDay(2026, 11, 29)),
        _on(const CalendarDay(2026, 11, 30)),
      ], firstWeekday: DateTime.monday),
      ['this week: 2026-11-28, 2026-11-29', '2026-11-01: 2026-11-30'],
    );
  });

  test('on a Sunday a US week has seven days left: up to Saturday is this '
      'week, though the tile names the weekday one day more', () {
    const sunday = CalendarDay(2026, 11, 22);
    expect(daysLeftInWeek(sunday, DateTime.sunday), 6);
    expect(
      _sections([
        _on(sunday),
        _on(const CalendarDay(2026, 11, 28)),
        // Seven days on: the tile still reads SUN, under November.
        _on(const CalendarDay(2026, 11, 29)),
      ], today: sunday),
      ['this week: 2026-11-22, 2026-11-28', '2026-11-01: 2026-11-29'],
    );
  });

  test('every weekday: the days left in its week', () {
    // Mon Nov 23 to Sun Nov 29, 2026.
    for (var i = 0; i < 7; i++) {
      final day = CalendarDay(2026, 11, 23 + i);
      expect(daysLeftInWeek(day, DateTime.monday), 6 - i, reason: '$day UK');
      expect(
        daysLeftInWeek(day, DateTime.sunday),
        i == 6 ? 6 : 5 - i,
        reason: '$day US',
      );
    }
  });

  test('nothing this week: the months alone, each once, in order, across '
      'the new year', () {
    expect(
      _sections([
        _on(const CalendarDay(2026, 12, 30)),
        _on(const CalendarDay(2026, 12, 31)),
        _on(const CalendarDay(2027, 1, 2)),
        _on(const CalendarDay(2027, 3, 1)),
      ]),
      [
        '2026-12-01: 2026-12-30, 2026-12-31',
        '2027-01-01: 2027-01-02',
        '2027-03-01: 2027-03-01',
      ],
    );
  });

  test('a timed event goes under the day it falls on on this phone', () {
    // 11:30 PM Saturday in Central is 12:30 AM Sunday in Eastern.
    final late = _on(_saturday, id: 'late', at: const ClockTime(23, 30));
    List<String?> monthsIn(FakeTimeZone zone) => [
      for (final section in eventSections(
        [late],
        today: _saturday,
        zone: zone,
        firstWeekday: DateTime.sunday,
      ))
        section.month?.isoDate,
    ];
    expect(monthsIn(FakeTimeZone.central), [null]);
    expect(monthsIn(FakeTimeZone.eastern), ['2026-11-01']);
  });

  test('no events, no headings', () {
    expect(_sections([]), isEmpty);
  });
}
