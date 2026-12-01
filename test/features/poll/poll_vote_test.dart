// A friend's page of a date poll (MvpPoll; set 4's build notes): the
// "Picking a day" chip, "Day not set yet · 7 PM", one row per day with Can
// and Can't, nothing picked until you answer, each tap saving at once and
// changeable until the host picks (Done when: "A vote can be changed until
// the pick, and not after"); the day read on the phone's own clock (Done
// when: "A phone set to Eastern votes on 9 PM for a poll made at 8 PM
// Central"); and no Pick, Nudge, RSVP or More for a friend (Done when:
// "Only the host sees Pick and Nudge").
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/router_path.dart';
import 'poll_test_kit.dart';

/// Game night with the votes the tests start from, among the seven: Sam
/// (host) Can on all; the days at 2, 4 and 3 of 7 who can.
({PollWorld world, String id}) gameNightWithVotes(
  TestPerson me, {
  ClockTime time = const ClockTime(19, 0),
  List<TestPerson>? members,
}) {
  final world = PollWorld(me, members: members);
  final id = world.gameNight(time: time);
  world.votes(id, {
    jordan: [false, true, true],
    riley: [true, true, false],
    casey: [null, true, null],
    morgan: [null, null, true],
  });
  return (world: world, id: id);
}

void main() {
  testWidgets('a friend sees the chip, the day not set, who picks, a row per '
      'day with nothing picked, and how to answer', (tester) async {
    final (:world, :id) = gameNightWithVotes(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.pollPickingChip)), findsOneWidget);
    expect(onEvent(find.text('Game night')), findsOneWidget);
    expect(onEvent(find.text('Day not set yet · 7 PM')), findsOneWidget);
    expect(onEvent(find.text(strings.eventHostedBy('Sam'))), findsOneWidget);
    expect(onEvent(find.text(strings.pollVoteHeading)), findsOneWidget);
    expect(
      onEvent(find.text(strings.pollVoteHostPicks('Sam'))),
      findsOneWidget,
    );
    for (final count in ['2 of 7 can', '4 of 7 can', '3 of 7 can']) {
      expect(dayRow(count), findsOneWidget);
      expect(choiceOn(tester, count).picked, isNull);
    }
    expect(onEvent(find.text('Friday')), findsNWidgets(2));
    expect(onEvent(find.text('Saturday')), findsOneWidget);
    expect(onEvent(find.text(strings.pollVoteStart)), findsOneWidget);
    expect(onEvent(find.text(strings.pollAnswersLink)), findsOneWidget);
  });

  testWidgets('a friend never sees Pick, Nudge, the RSVP or More', (
    tester,
  ) async {
    final (:world, :id) = gameNightWithVotes(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.pollPick)), findsNothing);
    expect(onEvent(find.text(strings.pollPickHeading)), findsNothing);
    expect(onEvent(find.byType(NudgeButton)), findsNothing);
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
    expect(onEvent(find.text(strings.eventWhosComing)), findsNothing);
    expect(moreButton, findsNothing);
  });

  testWidgets('a tap saves at once, the count ticks, and the line counts '
      'down to all answered', (tester) async {
    final (:world, :id) = gameNightWithVotes(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    await tapVote(tester, '4 of 7 can', strings.pollCan);
    expect(world.polls.voted.last, (optionId: '$id-day-2', available: true));
    expect(dayRow('5 of 7 can'), findsOneWidget);
    expect(choiceOn(tester, '5 of 7 can').picked, isTrue);
    expect(onEvent(find.text(strings.pollVoteLeft(2))), findsOneWidget);

    await tapVote(tester, '2 of 7 can', strings.pollCant);
    await tapVote(tester, '3 of 7 can', strings.pollCant);
    expect(
      onEvent(find.text(strings.pollVoteAllAnswered('Sam'))),
      findsOneWidget,
    );
    // Saved on the server: the page read it back.
    expect(world.events.eventWith(id)!.isPolling, isTrue);
    expect(choiceOn(tester, '2 of 7 can').picked, isFalse);
    expect(world.polls.voted, hasLength(3));
  });

  testWidgets('a vote can be changed until the pick', (tester) async {
    final (:world, :id) = gameNightWithVotes(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    await tapVote(tester, '4 of 7 can', strings.pollCan);
    await tapVote(tester, '5 of 7 can', strings.pollCant);
    expect(world.polls.voted.last, (optionId: '$id-day-2', available: false));
    expect(choiceOn(tester, '4 of 7 can').picked, isFalse);
  });

  testWidgets('and not after: once Sam has picked, a tap is refused and the '
      'page reads again and shows the event', (tester) async {
    final (:world, :id) = gameNightWithVotes(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    // Sam picks Saturday on his own phone.
    world.events.putPick(id, '$id-day-2');
    await tapVote(tester, '4 of 7 can', strings.pollCan);

    expect(onEvent(find.byType(AppChoice<bool>)), findsNothing);
    expect(onEvent(find.text(strings.pollPickingChip)), findsNothing);
    expect(onEvent(find.text('Sat, Dec 5 · 7 PM')), findsOneWidget);
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsOneWidget);
    expect(find.text(strings.pollVoteFailed), findsNothing);
  });

  testWidgets('a vote that doesn\'t save goes back with a toast; Retry sends '
      'it again', (tester) async {
    final (:world, :id) = gameNightWithVotes(alex);
    world.polls.voteFailure = const EventsFailure(EventsProblem.unreachable);
    await world.pump(tester);
    await openEvent(tester, id);

    await tapVote(tester, '4 of 7 can', strings.pollCan);
    expect(choiceOn(tester, '4 of 7 can').picked, isNull);
    expect(find.text(strings.pollVoteFailed), findsOneWidget);

    world.polls.voteFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(choiceOn(tester, '5 of 7 can').picked, isTrue);
  });

  testWidgets('a phone set to Eastern votes on 9 PM for a poll made at 8 PM '
      'Central', (tester) async {
    final (:world, :id) = gameNightWithVotes(
      alex,
      time: const ClockTime(20, 0),
    );
    await world.pump(tester, timeZone: FakeTimeZone.eastern);
    await openEvent(tester, id);

    expect(onEvent(find.text('Day not set yet · 9 PM')), findsOneWidget);
    await tapVote(tester, '4 of 7 can', strings.pollCan);
    final voted = world.events
        .optionsOf(id)
        .singleWhere((o) => o.id == world.polls.voted.last.optionId);
    expect(voted.start, isA<StartsAt>());
    expect(voted.start.timeIn(FakeTimeZone.eastern), const ClockTime(21, 0));
    expect(voted.start.timeIn(FakeTimeZone.central), const ClockTime(20, 0));
  });

  testWidgets('a poll with no time reads "Day not set yet"', (tester) async {
    final world = PollWorld(alex);
    final id = world.gameNight(noTime: true);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.pollDayNotSet)), findsOneWidget);
  });

  testWidgets('once the host has left, who picks reads plainly', (
    tester,
  ) async {
    // Sam has left; his votes stay on the server but don't count.
    final (:world, :id) = gameNightWithVotes(
      alex,
      members: [jordan, alex, riley, casey, morgan, taylor],
    );
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.pollVoteHostPicksNoHost)), findsOneWidget);
    expect(dayRow('2 of 6 can'), findsOneWidget);
    expect(dayRow('3 of 6 can'), findsOneWidget);
  });

  testWidgets('votes aren\'t live: the page reads them again when it shows '
      'again', (tester) async {
    final (:world, :id) = gameNightWithVotes(alex);
    await world.pump(tester);
    await openEvent(tester, id);
    expect(dayRow('4 of 7 can'), findsOneWidget);

    // Taylor votes on her own phone: nothing changes here yet.
    world.events.putVote(id, '$id-day-2', taylor.id, available: true);
    await tester.pumpAndSettle();
    expect(dayRow('4 of 7 can'), findsOneWidget);

    // The app leaves the front, for the app switcher, and comes back.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(dayRow('5 of 7 can'), findsOneWidget);
  });

  testWidgets('See everyone\'s answers opens Everyone\'s answers in the same '
      'tab', (tester) async {
    final (:world, :id) = gameNightWithVotes(alex);
    await world.pump(tester);
    await openEvent(tester, id);

    final link = onEvent(find.text(strings.pollAnswersLink));
    await tester.ensureVisible(link);
    await tester.pumpAndSettle();
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(routerPath(tester), '/events/answers/$id');
  });
}
