// Sprint 5's first "Done when" line, through the app's real repository on
// the LOCAL stack: "An event set to repeat every week has its next one a
// week later, made after the first ends, at the same clock time across a
// daylight-saving change."
//
//   1. Sam makes a weekly event for Thursday, Mar 11, 2027 at 7 PM Central
//      (CST), as the app sends it: zone name America/Chicago, Repeats Every
//      week.
//   2. While its day is still going (3 AM UTC on Mar 12, Chicago's Mar 11
//      9 PM) the server makes nothing: the group still has the one event.
//   3. After its day ends (7 AM UTC on Mar 12) the server makes the next:
//      Thursday, Mar 18 at 7 PM, which in Chicago is daylight time from
//      Mar 14, so 00:00 UTC on Mar 19 and not 01:00. Same title, place,
//      host, repeat and zone, no Secret Santa, no replies. Jordan, another
//      member, reads it as the app would, through upcoming.
//   4. Running it again makes nothing more.
//
// Nobody on a phone can run make_next_repeats: pg_cron does, as the
// database's owner, and the function is granted to nobody else. So this
// test runs it the way pg_cron does, as postgres inside the local database
// container (`docker exec ... psql`), with a moment to count from in place
// of now() (its `at` argument). The app, and this test's clients, still
// use only the publishable key: no key that bypasses row-level security
// is read, written or sent. It skips itself when docker or the container
// isn't there.
//
// Run it with the local stack up:
//   flutter test --tags local_stack --run-skipped test/local_stack/weekly_repeat_local_stack_test.dart
// A plain `flutter test` skips it: CI's Flutter job has no Supabase.
//
// It needs Sam and Jordan in no group or in the one Sam started;
// `supabase db reset` puts that back. The event's id comes from a seeded
// random source, so a second run finds it made, and the server's next one
// already there.
@Tags(['local_stack'])
library;

import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/ids/random_uuid.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/profile/profile_draft.dart';

import '../support/fake_time_zone.dart';
import 'local_stack.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

final weeklyId = randomUuid(Random(20261130));

const title = 'Weekly walk (repeat check)';

/// The database container's name from `supabase start` in this folder.
const dbContainer = 'supabase_db_Rounds';

/// Runs [sql] as postgres in the local database container, and returns its
/// output, or null when docker can't reach the container.
Future<String?> psql(String sql) async {
  try {
    final result = await Process.run('docker', [
      'exec',
      dbContainer,
      'psql',
      '-U',
      'postgres',
      '-tA',
      '-c',
      sql,
    ]);
    return result.exitCode == 0 ? (result.stdout as String).trim() : null;
  } on ProcessException {
    return null;
  }
}

void main() {
  late LocalStack stack;
  late LocalPerson asSam;
  late LocalPerson asJordan;

  setUpAll(() async {
    stack = await LocalStack.find();
    asSam = await stack.signInAs(sam);
    asJordan = await stack.signInAs(jordan);
  });
  tearDownAll(() => stack.close());

  Future<void> withProfile(LocalPerson who, int month, int day) async {
    if (await who.profiles.hasProfile(who.id)) return;
    await who.profiles.saveProfile(
      who.id,
      ProfileDraft(
        firstName: who.person.firstName,
        birthMonth: month,
        birthDay: day,
      ),
    );
  }

  test('the next weekly event is made after the first ends, at the same '
      'clock time across the spring change', () async {
    final probe = await psql('select 1');
    if (probe != '1') {
      markTestSkipped(
        'docker exec $dbContainer is not reachable: make_next_repeats '
        'can only be run as the database owner',
      );
      return;
    }

    await withProfile(asSam, 3, 14);
    await withProfile(asJordan, 6, 1);
    String groupId;
    try {
      groupId = await asSam.crew.startGroup('The Usuals');
    } on CrewFailure catch (failure) {
      expect(failure.problem, CrewProblem.alreadyInGroup);
      groupId = (await asSam.crew.myGroupId(sam.id))!;
    }
    if (await asJordan.crew.myGroupId(jordan.id) != groupId) {
      final invite = await asSam.crew.invite(groupId);
      expect(await asJordan.crew.joinGroup(invite.code), groupId);
    }

    // Thursday, Mar 11, 2027, 7 PM CST: 01:00 UTC on Mar 12 (the fixed
    // Central of the tests is CST, which is right for this day).
    await asSam.events.create(
      groupId,
      EventDraft(
        title: title,
        day: const CalendarDay(2027, 3, 11),
        time: const ClockTime(19, 0),
        repeat: EventRepeat.weekly,
        placeName: 'Sam’s Place',
      ),
      zone: FakeTimeZone.central,
      zoneName: 'America/Chicago',
      eventId: weeklyId,
    );

    // Jordan reads the group's events as of Mar 11 noon UTC, when the first
    // is still to come and the next is further on.
    Future<List<String>> seen() async {
      final list = await asJordan.events.upcoming(
        groupId,
        DateTime.utc(2027, 3, 11, 12),
      );
      return [
        for (final detail in list)
          if (detail.event.title == title) detail.event.id,
      ];
    }

    final first = await asJordan.events.event(weeklyId);
    expect(first.event.repeat, EventRepeat.weekly);
    expect(first.event.timeZone, 'America/Chicago');
    expect(first.event.start, StartsAt(DateTime.utc(2027, 3, 12, 1)));
    expect(first.event.endsAt, DateTime.utc(2027, 3, 12, 6));
    final before = await seen();
    expect(before, contains(weeklyId));

    // Its day is still going: nothing made.
    await psql("select public.make_next_repeats(at => '2027-03-12 03:00+00')");
    expect(await seen(), before, reason: 'nothing is made before it ends');

    // Its day is over: the next one is made, once.
    await psql("select public.make_next_repeats(at => '2027-03-12 07:00+00')");
    final after = await seen();
    expect(after.length, 2, reason: 'the first and the one the server made');
    final nextId = after.firstWhere((id) => id != weeklyId);
    final next = await asJordan.events.event(nextId);

    expect(next.event.title, title);
    expect(next.event.placeName, 'Sam’s Place');
    expect(next.event.creatorId, sam.id);
    expect(next.event.groupId, groupId);
    expect(next.event.repeat, EventRepeat.weekly);
    expect(next.event.timeZone, 'America/Chicago');
    expect(next.event.seriesId, first.event.seriesId);
    expect(next.event.secretSanta, isFalse);
    expect(next.answers, isEmpty, reason: 'replies are never copied');
    expect(
      next.event.start,
      StartsAt(DateTime.utc(2027, 3, 19, 0)),
      reason:
          '7 PM in Chicago on Mar 18, which is daylight time: 00:00 UTC, '
          'not the 01:00 UTC the first one had',
    );
    expect(next.event.endsAt, DateTime.utc(2027, 3, 19, 5));

    // A second run makes nothing more.
    await psql("select public.make_next_repeats(at => '2027-03-12 07:00+00')");
    expect(await seen(), after);
  });
}
