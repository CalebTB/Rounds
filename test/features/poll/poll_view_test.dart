// A poll's page model (PollView): counts over the group's active members
// only (Sprint 7, decision 2), your vote just tapped counted at once, the
// days ranked and the most-can days marked, Pick only on days still to
// come on this phone (decisions 4 and 5), and who hasn't answered with
// "Asked N days ago" from when the poll was sent (Caleb's decision 5).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/clock/phone_today.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/poll/poll_detail.dart';
import 'package:rounds/features/poll/poll_option.dart';
import 'package:rounds/features/poll/poll_view.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';

const zone = FakeTimeZone.central;

CrewMember member(String id, int order, {DateTime? joined}) => CrewMember(
  id: id,
  firstName: id[0].toUpperCase() + id.substring(1),
  birthMonth: 1,
  birthDay: 1,
  role: order == 1 ? CrewRole.owner : CrewRole.member,
  joinedAt: joined ?? DateTime.utc(2026, 1, order),
  joinOrder: order,
);

final crew = CrewGroup(
  id: 'g',
  name: 'The Usuals',
  ownerId: 'sam',
  members: [
    member('sam', 1),
    member('jordan', 2),
    member('alex', 3),
    member('riley', 4, joined: DateTime.utc(2026, 11, 27, 18)),
  ],
);

final sent = zone.momentAt(
  const CalendarDay(2026, 11, 26),
  const ClockTime(12, 0),
);

final poll = Event(
  id: 'p',
  groupId: 'g',
  creatorId: 'sam',
  title: 'Game night',
  start: null,
  endsAt: null,
  secretSanta: false,
  createdAt: sent,
  status: EventStatus.polling,
);

PollOption day(int n, CalendarDay on) => PollOption(
  id: 'd$n',
  start: StartsAt(zone.momentAt(on, const ClockTime(19, 0))),
);

final days = [
  day(1, const CalendarDay(2026, 11, 27)),
  day(2, const CalendarDay(2026, 12, 4)),
  day(3, const CalendarDay(2026, 12, 5)),
];

/// Sam's Can everywhere, Jordan Can on the 5th only, a leaver's Can on
/// the 4th that doesn't count.
final detail = PollDetail(
  options: days,
  votes: {
    'd1': {'sam': true},
    'd2': {'sam': true, 'gone': true, 'jordan': false},
    'd3': {'sam': true, 'jordan': true},
  },
  votedAt: {'sam': sent, 'jordan': sent, 'gone': sent},
);

/// Noon on Nov 28 in Central.
final today = PhoneToday.of(
  FakeClock(
    zone.momentAt(const CalendarDay(2026, 11, 28), const ClockTime(12, 0)),
  ),
  zone,
);

PollView viewAs(String personId, {Map<String, bool> picked = const {}}) =>
    PollView.of(
      event: poll,
      poll: detail,
      crew: crew,
      personId: personId,
      picked: picked,
      zone: zone,
      today: today,
    );

void main() {
  test('counts are over active members only, and leavers are left out', () {
    final view = viewAs('alex');
    expect(view.memberCount, 4);
    expect([for (final d in view.days) d.canCount], [1, 1, 2]);
    expect(view.answeredCount, 2);
  });

  test('your vote just tapped counts at once and makes you answered', () {
    final view = viewAs('alex', picked: {'d2': true});
    expect(view.days[1].canCount, 2);
    expect(view.days[1].myVote, isTrue);
    expect(view.answeredCount, 3);
    expect(view.leftToAnswer, 2);
  });

  test('ranked by Can, a tie keeping the earlier day; the most-can days '
      'marked', () {
    final view = viewAs('sam');
    expect([for (final d in view.ranked) d.option.id], ['d3', 'd1', 'd2']);
    expect([for (final d in view.days) d.mostCan], [false, false, true]);
  });

  test('a day before today on this phone is not still to come; today and '
      'later are', () {
    final view = viewAs('sam');
    expect([for (final d in view.days) d.stillToCome], [false, true, true]);
  });

  test('who has not answered: everyone but you and the host, asked from '
      'when it was sent, or from when they joined if later', () {
    final view = viewAs('sam');
    expect([for (final u in view.unanswered) u.member.id], ['alex', 'riley']);
    expect([for (final u in view.unanswered) u.askedDaysAgo], [2, 1]);
  });

  test('a pick marks Going those who said Can and the host, and leaves the '
      'rest to reply', () {
    final view = viewAs('sam');
    expect(view.goingIds['d3'], {'sam', 'jordan'});
    expect(view.goingIds['d2'], {'sam'});
    expect(
      [for (final m in view.leftToReply('d3', crew.members)) m.id],
      ['alex', 'riley'],
    );
  });
}
