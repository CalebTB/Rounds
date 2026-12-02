// Upcoming's headings with birthdays among the events (Caleb, Dec 2):
// each birthday under This week or its month, after the polls and every
// event on its day or before, a month of its own when no event has one,
// and two on one day by name.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/next_birthday.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/event_summary.dart';
import 'package:rounds/features/events/upcoming_sections.dart';

import '../../support/fake_time_zone.dart';

/// Saturday, Nov 28, 2026: the last day of a US week.
const _saturday = CalendarDay(2026, 11, 28);

EventSummary _on(CalendarDay? day, String id) => EventSummary(
  event: Event(
    id: id,
    groupId: 'group-1',
    creatorId: 'sam',
    title: id,
    start: day == null ? null : StartsOn(day),
    endsAt: DateTime.utc(2027),
    secretSanta: false,
    createdAt: DateTime.utc(2026, 11, 1),
    status: day == null ? EventStatus.polling : EventStatus.scheduled,
  ),
  myAnswer: null,
  goingCount: 0,
  maybeCount: 0,
  noCount: 0,
  goingIds: const [],
);

CrewMember _born(String name, CalendarDay day) => CrewMember(
  id: name,
  firstName: name,
  birthMonth: day.month,
  birthDay: day.day,
  role: CrewRole.member,
  joinedAt: DateTime.utc(2026, 11, 1),
  joinOrder: 1,
);

/// Each heading with its rows: "this week: a, b", a birthday as "*name".
List<String> _sections(
  List<EventSummary> events,
  List<CrewMember> members, {
  CalendarDay today = _saturday,
}) => [
  for (final section in upcomingSections(
    events,
    birthdaysSoon(members, today: today),
    today: today,
    zone: FakeTimeZone.central,
    firstWeekday: DateTime.sunday,
  ))
    '${section.month?.isoDate ?? 'this week'}: '
        '${[for (final entry in section.entries) switch (entry) {
            UpcomingEventEntry(:final summary) => summary.event.id,
            UpcomingBirthdayEntry(:final birthday) => '*${birthday.member.firstName}',
          }].join(', ')}',
];

CalendarDay _dec(int day) => CalendarDay(2026, 12, day);

void main() {
  test('with no birthdays, the events\' own headings', () {
    expect(
      _sections([_on(_saturday, 'Friendsgiving'), _on(_dec(3), 'Pizza')], []),
      ['this week: Friendsgiving', '2026-12-01: Pizza'],
    );
  });

  test('a birthday goes after every event on its day or before', () {
    expect(
      _sections(
        [
          _on(_saturday, 'Friendsgiving'),
          _on(_dec(3), 'Pizza'),
          _on(_dec(12), 'Holiday party'),
          _on(_dec(19), 'Swap'),
        ],
        [_born('Jordan', _dec(12)), _born('Alex', _dec(1))],
      ),
      [
        'this week: Friendsgiving',
        '2026-12-01: *Alex, Pizza, Holiday party, *Jordan, Swap',
      ],
    );
  });

  test('a birthday today is this week, after the polls and today\'s '
      'event', () {
    expect(
      _sections(
        [_on(null, 'Poll'), _on(_saturday, 'Friendsgiving')],
        [_born('Jordan', _saturday)],
      ),
      ['this week: Poll, Friendsgiving, *Jordan'],
    );
  });

  test('a birthday in a month with no event gets its heading, in order', () {
    expect(
      _sections(
        [_on(_saturday, 'Friendsgiving'), _on(_dec(28), 'Late')],
        [_born('Riley', CalendarDay(2026, 11, 29))],
      ),
      ['this week: Friendsgiving', '2026-11-01: *Riley', '2026-12-01: Late'],
    );
  });

  test('a This week of birthdays alone leads', () {
    expect(_sections([_on(_dec(3), 'Pizza')], [_born('Jordan', _saturday)]), [
      'this week: *Jordan',
      '2026-12-01: Pizza',
    ]);
  });

  test('two birthdays on one day go by name, after the day\'s event', () {
    expect(
      _sections(
        [_on(_dec(5), 'Party')],
        [_born('Riley', _dec(5)), _born('Alex', _dec(5))],
      ),
      ['2026-12-01: Party, *Alex, *Riley'],
    );
  });

  test('no events: the birthdays alone, under their headings', () {
    expect(_sections([], [_born('Jordan', _dec(15))]), ['2026-12-01: *Jordan']);
  });

  test('across a year end, a January birthday follows December\'s events '
      'under January of next year', () {
    expect(
      _sections(
        [_on(_dec(31), 'New Year')],
        [_born('Jordan', const CalendarDay(2027, 1, 3))],
        today: _dec(20),
      ),
      ['2026-12-01: New Year', '2027-01-01: *Jordan'],
    );
  });
}
