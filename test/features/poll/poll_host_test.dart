// The host's page of a date poll (MvpPollHost), Confirm the day
// (MvpPollPick) and Date set (MvpPollSet): the days ranked with Pick on
// each day still to come (Caleb's decision 4), Nudge for friends who
// haven't answered (Done when: "Only the host sees Pick and Nudge"), the
// host's own votes under them (decision 1), Cancel only in More (decision
// 3), a cancelled poll with the banner and no choices (decision 6), and
// the pick: asked first, then friends who said they can are Going and the
// rest are asked (Done when: "After Pick, friends who said they can are
// Going, the rest are asked").
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/cancelled_banner.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';
import 'package:rounds/features/poll/poll_day_row.dart';
import 'package:rounds/features/poll/poll_pick_card.dart';
import 'package:rounds/features/poll/poll_unanswered_card.dart';
import 'package:rounds/features/poll/poll_vote_card.dart';

import '../../support/app_harness.dart';
import 'poll_test_kit.dart';

/// Sam's Game night with the votes the tests start from, among the seven:
/// Sat, Dec 5 4 of 7, Fri, Dec 11 3, Fri, Dec 4 2; Alex and Taylor
/// haven't answered.
({PollWorld world, String id}) samsPoll() {
  final world = PollWorld(sam);
  final id = world.gameNight();
  world.votes(id, {
    jordan: [false, true, true],
    riley: [true, true, false],
    casey: [null, true, null],
    morgan: [null, null, true],
  });
  return (world: world, id: id);
}

/// The host's ranked rows' counts, top to bottom.
List<String> rankedCounts(WidgetTester tester) => [
  for (final row in tester.widgetList<PollDayRow>(
    onEvent(
      find.descendant(
        of: find.byType(PollPickCard),
        matching: find.byType(PollDayRow),
      ),
    ),
  ))
    row.count,
];

/// The ranked row whose count reads [count].
Finder rankedRow(String count) => onEvent(
  find.descendant(
    of: find.byType(PollPickCard),
    matching: find.widgetWithText(PollDayRow, count),
  ),
);

/// Its Pick.
Finder rankedPick(String count) => find.descendant(
  of: rankedRow(count),
  matching: find.widgetWithText(AppButton, strings.pollPick),
);

Future<void> pick(WidgetTester tester, String count) async {
  await tester.ensureVisible(rankedPick(count));
  await tester.pumpAndSettle();
  await tester.tap(rankedPick(count));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the host sees the days ranked, the most so far in mint with '
      'the plum Pick, and how many have answered', (tester) async {
    final (:world, :id) = samsPoll();
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.eventYoureHosting)), findsOneWidget);
    expect(onEvent(find.text(strings.pollPickHeading)), findsOneWidget);
    expect(onEvent(find.text(strings.pollPickAnswered(5, 7))), findsOneWidget);
    expect(rankedCounts(tester), [
      '4 of 7 can · most so far',
      '3 of 7 can',
      '2 of 7 can',
    ]);
    final lead = tester.widget<PollDayRow>(
      rankedRow('4 of 7 can · most so far'),
    );
    expect(lead.tone, DateTileState.mostCan);
    expect(lead.day, const CalendarDay(2026, 12, 5));
    expect(
      tester.widget<AppButton>(rankedPick('4 of 7 can · most so far')).tone,
      AppButtonTone.primary,
    );
    expect(
      tester.widget<AppButton>(rankedPick('3 of 7 can')).tone,
      AppButtonTone.secondary,
    );
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
  });

  testWidgets('friends who haven\'t answered are listed with Nudge, asked '
      'two days ago; a tap sends a poll nudge', (tester) async {
    final (:world, :id) = samsPoll();
    await world.pump(tester);
    await openEvent(tester, id);

    final titles = find.descendant(
      of: onEvent(find.byType(PollUnansweredCard)),
      matching: find.textContaining('answered'),
    );
    expect(
      [for (final title in tester.widgetList<Text>(titles)) title.data],
      [strings.pollNotAnswered('Alex'), strings.pollNotAnswered('Taylor')],
    );
    expect(onEvent(find.text(strings.pollAsked(2))), findsNWidgets(2));

    final nudge = find.descendant(
      of: onEvent(find.byKey(ValueKey(alex.id))),
      matching: find.byType(NudgeButton),
    );
    await tester.ensureVisible(nudge);
    await tester.pumpAndSettle();
    await tester.tap(nudge);
    await tester.pumpAndSettle();
    expect(world.nudges.sent, [
      (eventId: id, personId: alex.id, kind: NudgeKind.poll),
    ]);
  });

  testWidgets('the host\'s own votes sit under the Pick list, Can on every '
      'day, and can change', (tester) async {
    final (:world, :id) = samsPoll();
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.text(strings.pollVoteYours)), findsOneWidget);
    final choices = find.descendant(
      of: onEvent(find.byType(PollVoteCard)),
      matching: find.byType(AppChoice<bool>),
    );
    expect(
      [
        for (final choice in tester.widgetList<AppChoice<bool>>(choices))
          choice.picked,
      ],
      [true, true, true],
    );

    final cant = find.descendant(
      of: onEvent(find.byType(PollVoteCard)),
      matching: find.text(strings.pollCant),
    );
    await tester.ensureVisible(cant.first);
    await tester.pumpAndSettle();
    await tester.tap(cant.first);
    await tester.pumpAndSettle();
    expect(world.polls.voted.last, (optionId: '$id-day-1', available: false));
    expect(rankedCounts(tester).last, '1 of 7 can');
  });

  testWidgets('Pick shows only on days still to come on this phone; today '
      'still counts', (tester) async {
    final (:world, :id) = samsPoll();
    world.clock.current = zone.momentAt(
      const CalendarDay(2026, 12, 5),
      const ClockTime(21, 0),
    );
    await world.pump(tester);
    await openEvent(tester, id);

    expect(rankedPick('4 of 7 can · most so far'), findsOneWidget);
    expect(rankedPick('3 of 7 can'), findsOneWidget);
    expect(rankedPick('2 of 7 can'), findsNothing);
    expect(
      tester.widget<PollDayRow>(rankedRow('2 of 7 can')).tone,
      DateTileState.past,
    );
  });

  testWidgets('More has Cancel only; a cancelled poll has the banner, no '
      'chip, no day and no choices', (tester) async {
    final (:world, :id) = samsPoll();
    await world.pump(tester);
    await openEvent(tester, id);

    await tester.tap(moreButton);
    await tester.pumpAndSettle();
    final sheet = find.byType(AppSheetPanel);
    expect(
      find.descendant(of: sheet, matching: find.text(strings.pollMenuSubtitle)),
      findsOneWidget,
    );
    expect(find.text(strings.eventMenuEdit), findsNothing);
    expect(find.text(strings.eventMenuAddToCalendar), findsNothing);

    await tester.tap(find.text(strings.eventCancel));
    await tester.pumpAndSettle();
    await tester.tap(find.text(strings.eventCancelConfirm));
    await tester.pumpAndSettle();

    expect(world.events.eventWith(id)!.isCancelled, isTrue);
    expect(onEvent(find.byType(CancelledBanner)), findsOneWidget);
    expect(onEvent(find.text(strings.pollPickingChip)), findsNothing);
    expect(onEvent(find.textContaining('Day not set yet')), findsNothing);
    expect(onEvent(find.byType(AppChoice<bool>)), findsNothing);
    expect(onEvent(find.byType(AppChoice<RsvpResponse>)), findsNothing);
    expect(onEvent(find.text(strings.eventWhoWasComing)), findsNothing);
    expect(moreButton, findsNothing);
  });

  testWidgets('Pick asks first; Not yet leaves it as it was', (tester) async {
    final (:world, :id) = samsPoll();
    await world.pump(tester);
    await openEvent(tester, id);

    await pick(tester, '4 of 7 can · most so far');
    expect(find.text('Set it for Saturday, Dec 5?'), findsOneWidget);
    expect(
      find.text(
        strings.pollPickBody(
          strings.pollPickGoing(4),
          strings.pollPickRestMany,
        ),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text(strings.pollPickNotYet));
    await tester.pumpAndSettle();
    expect(world.polls.picked, isEmpty);
    expect(onEvent(find.text(strings.pollPickHeading)), findsOneWidget);
  });

  testWidgets('Set the date: friends who said they can are Going, the rest '
      'are asked, and the page is the event with the toast', (tester) async {
    final (:world, :id) = samsPoll();
    await world.pump(tester);
    await openEvent(tester, id);

    await pick(tester, '4 of 7 can · most so far');
    await tester.tap(find.text(strings.pollPickConfirm));
    await letToastLand(tester);
    expect(find.text(strings.pollPickDone(4)), findsOneWidget);
    await tester.pumpAndSettle();

    expect(world.polls.picked, [(eventId: id, optionId: '$id-day-2')]);
    final answers = (await world.events.event(id)).answers;
    expect(answers, {
      sam.id: RsvpResponse.going,
      jordan.id: RsvpResponse.going,
      riley.id: RsvpResponse.going,
      casey.id: RsvpResponse.going,
    });
    expect(onEvent(find.text(strings.pollPickingChip)), findsNothing);
    expect(onEvent(find.text('Sat, Dec 5 · 7 PM')), findsOneWidget);
    expect(onEvent(find.text(strings.eventWhosComing)), findsOneWidget);
    expect(counts(4, 0, 3), findsOneWidget);
    expect(rsvp(tester).picked, RsvpResponse.going);
    expect(onEvent(find.byType(AppChoice<bool>)), findsNothing);
  });

  testWidgets('a day over by the time it is sent says so and reads again', (
    tester,
  ) async {
    final (:world, :id) = samsPoll();
    world.polls.pickFailure = const EventsFailure(EventsProblem.dayPassed);
    await world.pump(tester);
    await openEvent(tester, id);

    await pick(tester, '4 of 7 can · most so far');
    await tester.tap(find.text(strings.pollPickConfirm));
    await tester.pumpAndSettle();
    expect(find.text(strings.pollPickDayPassed), findsOneWidget);
    expect(onEvent(find.text(strings.pollPickHeading)), findsOneWidget);
  });

  testWidgets('a pick that doesn\'t go says so; Retry sends it again without '
      'asking twice', (tester) async {
    final (:world, :id) = samsPoll();
    world.polls.pickFailure = const EventsFailure(EventsProblem.unreachable);
    await world.pump(tester);
    await openEvent(tester, id);

    await pick(tester, '4 of 7 can · most so far');
    await tester.tap(find.text(strings.pollPickConfirm));
    await tester.pumpAndSettle();
    expect(find.text(strings.pollPickFailed), findsOneWidget);

    world.polls.pickFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(world.polls.picked, hasLength(2));
    expect(find.byType(AppSheetPanel), findsNothing);
    expect(world.events.eventWith(id)!.isPolling, isFalse);
    expect(onEvent(find.text(strings.eventWhosComing)), findsOneWidget);
  });
}
