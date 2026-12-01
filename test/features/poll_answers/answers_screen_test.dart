// Everyone's answers (MvpPollGrid, MvpPollGridFive): the title, the line
// under it, the time, the people in order with their answers, the totals
// and the best day tinted, active members only; days on the phone's own
// clock; its loading, error, not-found and pull-down states; and votes
// read again when it shows (Sprint 7, decision 12).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/timing.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/events_providers.dart';
import 'package:rounds/features/poll_answers/answers_cells.dart';
import 'package:rounds/features/poll_answers/answers_skeleton.dart';

import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import 'answers_support.dart';

/// Jordan's phone: Sam's Game night on MvpPollGrid's three days, six of
/// the seven answered, Alex not yet.
Future<({AnswersWorld world, String id})> boardPoll() async {
  final world = AnswersWorld(jordan);
  final id = world.gameNight();
  world
    ..votes(id, jordan, [true, true, false])
    ..votes(id, riley, [true, true, true])
    ..votes(id, casey, [false, true, false])
    ..votes(id, morgan, [true, false, true])
    ..votes(id, taylor, [false, true, false]);
  return (world: world, id: id);
}

void main() {
  testWidgets('as MvpPollGrid draws it: back names the event, the title, '
      '"6 of 7 have answered. Saturday is ahead.", "All 7 PM", the days '
      'across the top', (tester) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(
      find.descendant(
        of: onAnswers(find.byType(TopBarBack)),
        matching: find.text('Game night'),
      ),
      findsOneWidget,
    );
    expect(onAnswers(find.text(strings.pollAnswersTitle)), findsOneWidget);
    expect(
      onAnswers(find.text('6 of 7 have answered. Saturday is ahead.')),
      findsOneWidget,
    );
    expect(onAnswers(find.text('All 7 PM')), findsOneWidget);
    final tiles = tester
        .widgetList<AnswersDayTile>(onAnswers(find.byType(AnswersDayTile)))
        .toList();
    expect([for (final t in tiles) t.day.day], [4, 5, 11]);
    // Dec 4 is eight days on from Thursday, Nov 26: its tile says DEC.
    expect(
      find.descendant(of: grid, matching: find.text('DEC')),
      findsNWidgets(3),
    );
  });

  testWidgets('people down the side: You first, then the host, then those '
      'who answered, then those who haven\'t, each in join order', (
    tester,
  ) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(namesDown(tester), [
      'Jordan',
      'Sam',
      'Riley',
      'Casey',
      'Morgan',
      'Taylor',
      'Alex',
    ]);
    // Your own row reads "You", with your face.
    expect(
      find.descendant(of: grid, matching: find.text(strings.pollAnswersYou)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: grid, matching: find.text('Jordan')),
      findsNothing,
    );
    expect(marksDown(tester), [
      [true, true, false],
      [true, true, true],
      [true, true, true],
      [false, true, false],
      [true, false, true],
      [false, true, false],
      [null, null, null],
    ]);
    expect(
      find.descendant(
        of: grid,
        matching: find.text(strings.pollAnswersNoAnswerMark),
      ),
      findsNWidgets(3),
    );
  });

  testWidgets('"Can make it" totals each day, and the day most can make is '
      'tinted', (tester) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(onAnswers(find.text(strings.pollAnswersTotal)), findsOneWidget);
    expect(totalsAcross(tester), [4, 5, 3]);
    expect(tintedAcross(tester), [false, true, false]);
  });

  testWidgets('the host sees themselves as You, first, Can on every day', (
    tester,
  ) async {
    final world = AnswersWorld(sam);
    final id = world.gameNight();
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(namesDown(tester).first, 'Sam');
    expect(marksDown(tester).first, [true, true, true]);
    expect(
      onAnswers(find.text('1 of 7 has answered. 3 days are tied.')),
      findsOneWidget,
    );
    expect(tintedAcross(tester), [true, true, true]);
  });

  testWidgets('a tie of two names both days; a weekday offered twice is '
      'named by its date', (tester) async {
    final world = AnswersWorld(jordan);
    final id = world.gameNight();
    world
      ..votes(id, jordan, [false, true, true])
      ..votes(id, riley, [false, true, true]);
    await world.pump(tester);
    await openAnswers(tester, id);

    // Dec 5 is a Saturday, Dec 11 a Friday, as is Dec 4, so Friday is
    // named by its date.
    expect(
      onAnswers(
        find.text('3 of 7 have answered. Saturday and Fri, Dec 11 are tied.'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('nobody able to make any day says so, and nothing is tinted', (
    tester,
  ) async {
    final world = AnswersWorld(sam);
    final id = world.gameNight();
    world.votes(id, sam, [false, false, false]);
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(
      onAnswers(
        find.text('1 of 7 has answered. ${strings.pollAnswersNobodyCan}'),
      ),
      findsOneWidget,
    );
    expect(tintedAcross(tester), [false, false, false]);
    expect(totalsAcross(tester), [0, 0, 0]);
  });

  testWidgets('a member who has left is neither shown nor counted', (
    tester,
  ) async {
    final (:world, :id) = await boardPoll();
    world.votesOf(id, 'gone-person', [false, false, true]);
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(namesDown(tester), hasLength(7));
    expect(totalsAcross(tester), [4, 5, 3]);
    expect(
      onAnswers(find.text('6 of 7 have answered. Saturday is ahead.')),
      findsOneWidget,
    );
  });

  testWidgets('a poll with no time has no time line', (tester) async {
    final world = AnswersWorld(jordan);
    final id = world.gameNight(timed: false);
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(onAnswers(find.textContaining('All ')), findsNothing);
    expect(totalsAcross(tester), [1, 1, 1]);
  });

  testWidgets('a phone set to Eastern reads a poll made for 7 PM Central '
      'as 8 PM', (tester) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester, zone: FakeTimeZone.eastern);
    await openAnswers(tester, id);
    expect(onAnswers(find.text('All 8 PM')), findsOneWidget);
  });

  testWidgets('on a phone set to 24-hour time it reads 24-hour time', (
    tester,
  ) async {
    tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
    addTearDown(tester.platformDispatcher.clearAlwaysUse24HourTestValue);
    final (:world, :id) = await boardPoll();
    await world.pump(tester, zone: FakeTimeZone.eastern);
    await openAnswers(tester, id);
    expect(onAnswers(find.text('All 20:00')), findsOneWidget);
  });

  testWidgets('a day-only poll keeps its dates on a phone in another zone', (
    tester,
  ) async {
    final world = AnswersWorld(jordan);
    final id = world.gameNight(timed: false);
    await world.pump(tester, zone: const FakeTimeZone(Duration(hours: 9)));
    await openAnswers(tester, id);

    final tiles = tester
        .widgetList<AnswersDayTile>(onAnswers(find.byType(AnswersDayTile)))
        .toList();
    expect([for (final t in tiles) t.day.day], [4, 5, 11]);
  });

  testWidgets('the five-day poll shows five columns and their totals', (
    tester,
  ) async {
    final world = AnswersWorld(jordan);
    final id = world.gameNight(days: fiveDays);
    world.votes(id, jordan, [true, true, true, false, true]);
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(totalsAcross(tester), [2, 2, 2, 1, 2]);
    expect(tintedAcross(tester), [true, true, true, false, true]);
    expect(
      onAnswers(find.text('2 of 7 have answered. 4 days are tied.')),
      findsOneWidget,
    );
  });

  testWidgets('its first load shows the skeleton, then the grid', (
    tester,
  ) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    final hold = world.events.hold = Completer();
    await openAnswers(tester, id, settle: false);
    await tester.pump(LoadingTiming.quietFor * 2);
    expect(onAnswers(find.byType(AnswersSkeleton)), findsOneWidget);

    hold.complete();
    world.events.hold = null;
    await tester.pumpAndSettle();
    expect(onAnswers(find.byType(AnswersSkeleton)), findsNothing);
    expect(grid, findsOneWidget);
  });

  testWidgets('a failed load shows the error state, and Try again loads it', (
    tester,
  ) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    world.events.eventError = const EventsFailure(EventsProblem.unreachable);
    await openAnswers(tester, id);
    expect(onAnswers(find.text(strings.eventLoadFailedTitle)), findsOneWidget);

    world.events.eventError = null;
    await tester.tap(onAnswers(find.text(strings.errorStateTryAgain)));
    await tester.pumpAndSettle();
    expect(grid, findsOneWidget);
  });

  testWidgets('an event that isn\'t there says so and offers the way back', (
    tester,
  ) async {
    final world = AnswersWorld(jordan);
    await world.pump(tester);
    await openAnswers(tester, 'no-such-event');
    expect(onAnswers(find.text(strings.eventNotFoundTitle)), findsOneWidget);

    await tester.tap(onAnswers(find.text(strings.eventNotFoundBack('Events'))));
    await tester.pumpAndSettle();
    expect(find.byType(AnswersSkeleton), findsNothing);
    expect(onAnswers(find.text(strings.eventNotFoundTitle)), findsNothing);
  });

  testWidgets('an event that was never a poll says so too', (tester) async {
    final world = AnswersWorld(jordan);
    final id = world.events.addEvent(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Friendsgiving',
      start: const StartsOn(CalendarDay(2026, 11, 28)),
    );
    await world.pump(tester);
    await openAnswers(tester, id);
    expect(onAnswers(find.text(strings.eventNotFoundTitle)), findsOneWidget);
  });

  testWidgets('after the pick the votes stay, read-only, so the grid still '
      'shows', (tester) async {
    final (:world, :id) = await boardPoll();
    world.events.putPick(id, world.events.optionsOf(id)[1].id);
    await world.pump(tester);
    await openAnswers(tester, id);
    expect(totalsAcross(tester), [4, 5, 3]);
  });

  testWidgets('a pull down reads the votes again', (tester) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    await openAnswers(tester, id);
    expect(marksDown(tester).last, [null, null, null]);

    world.votes(id, alex, [true, true, true]);
    await tester.fling(
      onAnswers(find.byType(Scrollable)).first,
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();
    expect(totalsAcross(tester), [5, 6, 4]);
    expect(
      onAnswers(find.text('7 of 7 have answered. Saturday is ahead.')),
      findsOneWidget,
    );
  });

  testWidgets('opened while the poll\'s page already holds the event, it '
      'reads the votes again rather than show what that page read', (
    tester,
  ) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    // What the poll's page under it would hold: the event, read once.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(AppTabBar)),
    );
    final held = container.listen(eventDetailProvider(id), (_, _) {});
    addTearDown(held.close);
    await container.read(eventDetailProvider(id).future);

    // A friend votes meanwhile.
    world.votes(id, alex, [true, true, true]);
    await openAnswers(tester, id);
    expect(totalsAcross(tester), [5, 6, 4]);
  });

  testWidgets('votes are read again when its tab is picked again', (
    tester,
  ) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    await openAnswers(tester, id);
    final reads = world.events.eventsAsked.length;

    // A friend votes; leave for Home and come back.
    world.votes(id, alex, [true, true, true]);
    await tester.tap(tabBarLabel(strings.tabHome));
    await tester.pumpAndSettle();
    await tester.tap(tabBarLabel(strings.tabEvents));
    await tester.pumpAndSettle();
    expect(world.events.eventsAsked.length, greaterThan(reads));
    expect(totalsAcross(tester), [5, 6, 4]);
  });

  testWidgets('it opens inside Home too, keeping the tab bar', (tester) async {
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    await openAnswers(tester, id, tab: AppRoutes.home);
    expect(grid, findsOneWidget);
    expect(find.byType(AppTabBar), findsOneWidget);
    expect(
      find.descendant(
        of: onAnswers(find.byType(TopBarBack)),
        matching: find.text('Game night'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a screen reader hears each mark\'s word, each day\'s date and '
      'each total', (tester) async {
    final semantics = tester.ensureSemantics();
    final (:world, :id) = await boardPoll();
    await world.pump(tester);
    await openAnswers(tester, id);

    expect(
      find.bySemanticsLabel('Saturday, December 5, most can make it'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Friday, December 4'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('5 can make it')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp(r'Alex\s+No answer yet')),
      findsOneWidget,
    );
    semantics.dispose();
  });
}
