// Sprint 7's "Done when" list, walked through the real screens on fakes with
// friends on phones of their own (test/support/friend_phones.dart), one fake
// server, the clock set to noon on Saturday, Nov 28 in Central.
//
// Each line, and where it is checked:
//
//   1. "A poll can't be sent with 1 day, and the server refuses a sixth."
//      Start a poll: poll_form/start_poll_screen_test.dart (Send stays off
//      with 1 day; the Add tile goes at 5). The server: supabase/tests/
//      create_poll_test.sql and test/local_stack/
//      date_poll_local_stack_test.dart (1 day and 6 refused through the
//      app's real repository, 5 sent).
//   2. "Five days and seven names fit on the smallest phone with no
//      sideways scrolling." poll_answers/answers_sizes_test.dart (the
//      320-point phone at the largest text); the real phone's grid is a
//      written step (docs/sprints/sprint-7.md).
//   3. "A phone set to Eastern votes on 9 PM for a poll made at 8 PM
//      Central." The test here: Sam's phone on Central reads 8 PM, Jordan's
//      on Eastern 9 PM, and his vote lands on the same moment.
//   4. "After Pick, friends who said they can are Going, the rest are
//      asked, and everyone gets the push." The test here for who is Going
//      and who is asked, on three phones. The push is a row for each
//      member but the host (supabase/tests/vote_and_pick_test.sql,
//      notifications_test.sql, date_poll_local_stack_test.dart) and the
//      bell's row (inbox/inbox_poll_test.dart); the push reaching a phone
//      is a step on a real phone, since Firebase doesn't exist yet.
//   5. "A vote can be changed until the pick, and not after." The first
//      test: Jordan changes his vote twice, then his stale page is refused
//      once Sam has picked, and reads the event.
//   6. "Only the host sees Pick and Nudge." The test here: on Jordan's,
//      Casey's and Alex's phones before the pick, and Sam's after.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_time_zone.dart';
import '../../support/friend_phones.dart';
import '../../support/real_font.dart';
import 'poll_test_kit.dart' hide PollWorld;

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];
final taylor = testPeople[6];

/// Game night, sent by Sam from his phone on Central at 8 PM on Fri, Dec 4,
/// Sat, Dec 5 and Fri, Dec 11, two days before the clock, and the votes so
/// far: Sat 4 of 7 can, Fri, Dec 11 3, Fri, Dec 4 2. Jordan, Casey and Alex
/// haven't answered.
String sendGameNight(FriendPhones server) {
  final id = server.events.addPoll(
    groupId: server.groupId,
    creatorId: sam.id,
    title: 'Game night',
    days: pollDays,
    time: const ClockTime(20, 0),
    createdAt: noonInCentral.subtract(const Duration(days: 2)),
    timeZone: 'America/Chicago',
    dayZone: FakeTimeZone.central,
  );
  for (final entry in {
    riley: [true, true, false],
    morgan: [null, true, true],
    taylor: [null, true, true],
  }.entries) {
    final (person, votes) = (entry.key, entry.value);
    for (final (i, vote) in votes.indexed) {
      if (vote == null) continue;
      server.events.putVote(id, '$id-day-${i + 1}', person.id, available: vote);
    }
  }
  return id;
}

/// Jordan's votes on the server, by day.
Future<Map<String, bool>> jordansVotes(FriendPhones server, String id) async {
  final poll = (await server.events.event(id)).poll!;
  return {
    for (final option in poll.options)
      if (poll.voteOf(option.id, jordan.id) != null)
        option.id: poll.voteOf(option.id, jordan.id)!,
  };
}

void main() {
  setUpAll(() async {
    await loadRoboto();
    await loadRobotoAsIphoneFont();
  });

  testWidgets(
    'Sam has sent a poll for 8 PM Central; Jordan on Eastern sees 9 PM '
    'and votes; Sam picks; friends who said Can are Going, the rest are '
    'asked; a vote can be changed until then, and not after; only Sam sees '
    'Pick and Nudge',
    (tester) async {
      final server = FriendPhones(clock: FakeClock(noonInCentral));
      final sams = FriendPhone(sam, FakeTimeZone.central, ids: FakeIdMaker());
      final jordans = FriendPhone(jordan, FakeTimeZone.eastern);
      final caseys = FriendPhone(casey, FakeTimeZone.central);
      final alexs = FriendPhone(alex, FakeTimeZone.central);
      final id = sendGameNight(server);

      // Line 6, before the pick: a friend's page has neither Pick nor Nudge,
      // on Central or on Eastern.
      for (final (phone, time) in [
        (caseys, '8 PM'),
        (alexs, '8 PM'),
        (jordans, '9 PM'),
      ]) {
        final who = phone.person.firstName;
        await server.restart(tester, phone);
        await openEvent(tester, id);
        expect(
          onEvent(find.text('Day not set yet · $time')),
          findsOneWidget,
          reason: who,
        );
        expect(onEvent(find.text(strings.pollPick)), findsNothing, reason: who);
        expect(
          onEvent(find.text(strings.pollPickHeading)),
          findsNothing,
          reason: who,
        );
        expect(onEvent(find.byType(NudgeButton)), findsNothing, reason: who);
        expect(onEvent(find.byType(AppChoice<bool>)), findsNWidgets(3));
      }

      // Line 3 and 5: on Eastern, Jordan votes, and changes his vote.
      await server.show(tester, jordans);
      await tapVote(tester, '4 of 7 can', strings.pollCan);
      final saturday = server.events
          .optionsOf(id)
          .singleWhere((each) => each.id == '$id-day-2');
      expect(await jordansVotes(server, id), {'$id-day-2': true});
      expect(
        (saturday.start as StartsAt).timeIn(FakeTimeZone.eastern),
        const ClockTime(21, 0),
      );
      expect(
        (saturday.start as StartsAt).timeIn(FakeTimeZone.central),
        const ClockTime(20, 0),
      );
      await tapVote(tester, '5 of 7 can', strings.pollCant);
      expect(await jordansVotes(server, id), {'$id-day-2': false});
      await tapVote(tester, '4 of 7 can', strings.pollCan);
      expect(await jordansVotes(server, id), {'$id-day-2': true});
      expect(choiceOn(tester, '5 of 7 can').picked, isTrue);

      // Line 6: Sam's phone, on Central, has Pick on each day and a Nudge for
      // each friend who hasn't answered: Casey and Alex, not Jordan.
      await server.restart(tester, sams);
      await openEvent(tester, id);
      expect(onEvent(find.text('Day not set yet · 8 PM')), findsOneWidget);
      expect(onEvent(find.text(strings.pollPickHeading)), findsOneWidget);
      expect(onEvent(find.text(strings.pollPick)), findsNWidgets(3));
      expect(onEvent(find.byType(NudgeButton)), findsNWidgets(2));
      expect(
        onEvent(find.text(strings.pollNotAnswered('Jordan'))),
        findsNothing,
      );
      expect(
        onEvent(find.text(strings.pollNotAnswered('Casey'))),
        findsOneWidget,
      );
      expect(
        onEvent(find.text(strings.pollNotAnswered('Alex'))),
        findsOneWidget,
      );

      // Line 4: Sam picks Saturday, which five can make.
      await tapPick(tester, '5 of 7 can · most so far');
      await tester.tap(find.text(strings.pollPickConfirm));
      await letToastLand(tester);
      await tester.pumpAndSettle();
      expect(server.events.eventWith(id)!.isPolling, isFalse);
      expect(await server.events.event(id).then((e) => e.answers), {
        sam.id: RsvpResponse.going,
        riley.id: RsvpResponse.going,
        morgan.id: RsvpResponse.going,
        taylor.id: RsvpResponse.going,
        jordan.id: RsvpResponse.going,
      });
      expect(onEvent(find.text('Sat, Dec 5 · 8 PM')), findsOneWidget);
      expect(onEvent(find.text(strings.pollPick)), findsNothing);
      expect(onEvent(find.byType(NudgeButton)), findsNothing);

      // Line 4: Casey, who didn't vote, is asked to reply, not Going.
      await server.restart(tester, caseys);
      await openEvent(tester, id);
      expect(onEvent(find.text('Sat, Dec 5 · 8 PM')), findsOneWidget);
      expect(onEvent(find.byType(AppChoice<bool>)), findsNothing);
      expect(rsvp(tester).picked, isNull);

      // Line 5, after the pick: Jordan's phone still shows the poll as he
      // left it. A tap is refused, the page reads again, and is the event,
      // 9 PM on Eastern, with him Going; his Can on Saturday is kept.
      await server.show(tester, jordans);
      expect(onEvent(find.text(strings.pollPickingChip)), findsOneWidget);
      await tapVote(tester, '2 of 7 can', strings.pollCan);
      expect(onEvent(find.byType(AppChoice<bool>)), findsNothing);
      expect(onEvent(find.text('Sat, Dec 5 · 9 PM')), findsOneWidget);
      expect(rsvp(tester).picked, RsvpResponse.going);
      expect(find.text(strings.pollVoteFailed), findsNothing);
      expect(await jordansVotes(server, id), {'$id-day-2': true});
      expect(onEvent(find.text(strings.pollPick)), findsNothing);
      expect(onEvent(find.byType(NudgeButton)), findsNothing);
    },
  );
}
