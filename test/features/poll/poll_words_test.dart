// How a poll's page words its parts: the day line read on this phone's
// clock (Sprint 7, decision 3), and the confirm sheet's line naming one or
// two left to reply and "the rest" past that (MvpPollPick, MotionPoll).
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/poll/poll_option.dart';
import 'package:rounds/features/poll/poll_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';

CrewMember named(String name) => CrewMember(
  id: name,
  firstName: name,
  birthMonth: 1,
  birthDay: 1,
  role: CrewRole.member,
  joinedAt: DateTime.utc(2026),
  joinOrder: 1,
);

void main() {
  setUpAll(() => initializeDateFormatting('en'));

  final eightCentral = [
    PollOption(
      id: 'd1',
      start: StartsAt(
        FakeTimeZone.central.momentAt(
          const CalendarDay(2026, 12, 4),
          const ClockTime(20, 0),
        ),
      ),
    ),
  ];

  test('the day line reads the time on this phone\'s clock', () {
    expect(
      strings.pollWhen(
        eightCentral,
        FakeTimeZone.central,
        twentyFourHour: false,
      ),
      'Day not set yet · 8 PM',
    );
    expect(
      strings.pollWhen(
        eightCentral,
        FakeTimeZone.eastern,
        twentyFourHour: false,
      ),
      'Day not set yet · 9 PM',
    );
    expect(
      strings.pollWhen(
        eightCentral,
        FakeTimeZone.eastern,
        twentyFourHour: true,
      ),
      'Day not set yet · 21:00',
    );
  });

  test('a poll with no time reads "Day not set yet"', () {
    expect(
      strings.pollWhen(
        const [PollOption(id: 'd1', start: StartsOn(CalendarDay(2026, 12, 4)))],
        FakeTimeZone.eastern,
        twentyFourHour: false,
      ),
      'Day not set yet',
    );
  });

  test('the confirm line names one or two left to reply, and "the rest" '
      'past that', () {
    expect(
      strings.pollPickLine(
        goingCount: 6,
        leftToReply: [named('Dana'), named('Alex')],
      ),
      'The 6 friends who can make it are marked Going. Dana and Alex are '
      'asked to reply. Everyone is told the day.',
    );
    expect(
      strings.pollPickLine(goingCount: 7, leftToReply: [named('Alex')]),
      'The 7 friends who can make it are marked Going. Alex is asked to '
      'reply. Everyone is told the day.',
    );
    expect(
      strings.pollPickLine(
        goingCount: 2,
        leftToReply: [named('A'), named('B'), named('C')],
      ),
      'The 2 friends who can make it are marked Going. The rest are asked '
      'to reply. Everyone is told the day.',
    );
    expect(
      strings.pollPickLine(goingCount: 8, leftToReply: const []),
      'The 8 friends who can make it are marked Going. Everyone is told the '
      'day.',
    );
    expect(
      strings.pollPickLine(goingCount: 1, leftToReply: [named('Alex')]),
      'You’re marked Going. Alex is asked to reply. Everyone is told the '
      'day.',
    );
  });

  test('the toast counts those marked Going', () {
    expect(strings.pollPickDone(6), 'Date set. 6 friends are marked Going.');
  });
}
