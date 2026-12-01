// Nudge on the guest list (MvpGuests; build notes, set 3, "Only the host
// sees Nudge"; Sprint 6): the host sees it on each No reply yet row but
// their own, members never do, and never on a cancelled or past event. A
// tap sends it at once and it turns to Nudged, as it reads for anyone
// nudged in the last day; each way a nudge can be refused says so.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/guests_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/nudge/nudge_failure.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';

import '../../support/app_harness.dart';
import 'event_test_kit.dart';

Finder onGuests(Finder finder) =>
    find.descendant(of: find.byType(GuestsScreen), matching: finder);

/// The names whose rows end in Nudge, top to bottom.
List<String> nudgeRows(WidgetTester tester) => [
  for (final row in tester.widgetList<AppListRow>(
    onGuests(find.byType(AppListRow)),
  ))
    if (row.trailing != null) row.title,
];

/// [name]'s Nudge.
NudgeButton nudgeOf(WidgetTester tester, String name) => tester.widget(
  find.descendant(
    of: onGuests(find.widgetWithText(AppListRow, name)),
    matching: find.byType(NudgeButton),
  ),
);

/// Taps [name]'s Nudge and lets it land. A toast that leaves by itself
/// would be gone once everything settles: with [toastStays] false it is
/// caught on screen instead.
Future<void> tapNudge(
  WidgetTester tester,
  String name, {
  bool toastStays = true,
}) async {
  await tester.tap(
    find.descendant(
      of: onGuests(find.widgetWithText(AppListRow, name)),
      matching: find.byType(NudgeButton),
    ),
  );
  if (toastStays) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
    await tester.pump(AppDurations.durationSlow);
    await tester.pump(AppDurations.durationBase);
  }
}

/// The guest list of Friendsgiving, Jordan's, as [me] sees it, with Riley
/// going and Sam maybe: Jordan, Alex, Casey, Morgan and Taylor no reply.
Future<(EventWorld, String)> openList(
  WidgetTester tester, {
  TestPerson? me,
  bool cancelled = false,
}) async {
  final world = EventWorld(me ?? jordan);
  final id = world.friendsgiving(cancelled: cancelled);
  world.answers(id, {riley: RsvpResponse.going, sam: RsvpResponse.maybe});
  await world.pump(tester);
  openGuestsOn(tester, id);
  await tester.pumpAndSettle();
  return (world, id);
}

void main() {
  testWidgets('the host sees Nudge on each No reply yet row but their own, '
      'and nowhere else', (tester) async {
    await openList(tester);
    expect(nudgeRows(tester), ['Alex', 'Casey', 'Morgan', 'Taylor']);
    expect(onGuests(find.byType(NudgeButton)), findsNWidgets(4));
    for (final name in ['You', 'Riley', 'Sam']) {
      expect(
        find.descendant(
          of: onGuests(find.widgetWithText(AppListRow, name)),
          matching: find.byType(NudgeButton),
        ),
        findsNothing,
      );
    }
    expect(onGuests(find.text(strings.nudgeButton)), findsNWidgets(4));
  });

  testWidgets('a member never sees Nudge', (tester) async {
    await openList(tester, me: alex);
    expect(onGuests(find.byType(NudgeButton)), findsNothing);
    expect(onGuests(find.text(strings.nudgeButton)), findsNothing);
  });

  testWidgets('a cancelled event\'s list has no Nudge, even for the host', (
    tester,
  ) async {
    await openList(tester, cancelled: true);
    expect(onGuests(find.text(strings.eventWhoWasComing)), findsOneWidget);
    expect(onGuests(find.byType(NudgeButton)), findsNothing);
  });

  testWidgets('a past event\'s list has no Nudge, even for the host', (
    tester,
  ) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    // Its day is over in its zone at midnight: the next noon it is past.
    world.clock.current = zone.momentAt(
      const CalendarDay(2026, 11, 29),
      const ClockTime(12, 0),
    );
    await world.pump(tester);
    openGuestsOn(tester, id);
    await tester.pumpAndSettle();
    expect(onGuests(find.text(strings.guestsTitle)), findsOneWidget);
    expect(onGuests(find.byType(NudgeButton)), findsNothing);
  });

  testWidgets('a tap sends it at once, and it turns to Nudged', (tester) async {
    final (world, id) = await openList(tester);
    await tapNudge(tester, 'Morgan');
    expect(world.nudges.sent, [
      (eventId: id, personId: morgan.id, kind: NudgeKind.rsvp),
    ]);
    expect(nudgeOf(tester, 'Morgan').state, NudgeButtonState.nudged);
    expect(nudgeOf(tester, 'Alex').state, NudgeButtonState.ready);
    // Landing is quiet: no toast.
    expect(find.text(strings.nudgeTooSoon('Morgan')), findsNothing);
    expect(find.text(strings.nudgeFailed('Morgan')), findsNothing);
  });

  testWidgets('someone nudged in the last day reads Nudged when the list '
      'opens', (tester) async {
    final world = EventWorld(jordan);
    final id = world.friendsgiving();
    world.nudges.nudgedBefore.add((
      eventId: id,
      personId: casey.id,
      kind: NudgeKind.rsvp,
    ));
    // A Secret Santa nudge isn't a reply nudge.
    world.nudges.nudgedBefore.add((
      eventId: id,
      personId: alex.id,
      kind: NudgeKind.santa,
    ));
    await world.pump(tester);
    openGuestsOn(tester, id);
    await tester.pumpAndSettle();
    expect(nudgeOf(tester, 'Casey').state, NudgeButtonState.nudged);
    expect(nudgeOf(tester, 'Alex').state, NudgeButtonState.ready);
  });

  testWidgets('a pull down reads who was nudged again', (tester) async {
    final (world, _) = await openList(tester);
    final reads = world.nudges.reads;
    await tester.fling(
      onGuests(find.byType(Scrollable)).first,
      const Offset(0, 500),
      1000,
    );
    await tester.pumpAndSettle();
    expect(world.nudges.reads, greaterThan(reads));
  });

  group('refused', () {
    testWidgets('already nudged today: it turns to Nudged and says so', (
      tester,
    ) async {
      final (world, _) = await openList(tester);
      world.nudges.sendFailure = NudgeProblem.tooSoon;
      await tapNudge(tester, 'Taylor', toastStays: false);
      expect(nudgeOf(tester, 'Taylor').state, NudgeButtonState.nudged);
      expect(find.text(strings.nudgeTooSoon('Taylor')), findsOneWidget);
    });

    testWidgets('nothing to nudge, as they just answered: the list is read '
        'again and says so', (tester) async {
      final (world, id) = await openList(tester);
      world.nudges.sendFailure = NudgeProblem.nothingToNudge;
      // Casey answers on their own phone before the nudge lands.
      world.events.putAnswer(id, casey.id, RsvpResponse.going);
      await tapNudge(tester, 'Casey', toastStays: false);
      expect(find.text(strings.nudgeAnswered('Casey')), findsOneWidget);
      expect(nudgeRows(tester), ['Alex', 'Morgan', 'Taylor']);
      expect(
        find.descendant(
          of: onGuests(find.widgetWithText(AppListRow, 'Casey')),
          matching: find.byType(NudgeButton),
        ),
        findsNothing,
      );
    });

    testWidgets('no connection: Nudge comes back, and Retry sends it', (
      tester,
    ) async {
      final (world, id) = await openList(tester);
      world.nudges.sendFailure = NudgeProblem.unreachable;
      await tapNudge(tester, 'Alex');
      expect(find.text(strings.nudgeFailed('Alex')), findsOneWidget);
      expect(nudgeOf(tester, 'Alex').state, NudgeButtonState.ready);
      expect(world.nudges.sent, isEmpty);

      world.nudges.sendFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(world.nudges.sent, [
        (eventId: id, personId: alex.id, kind: NudgeKind.rsvp),
      ]);
      expect(nudgeOf(tester, 'Alex').state, NudgeButtonState.nudged);
    });

    testWidgets('cancelled meanwhile: it says so, and Retry reads the list '
        'again, which has no Nudge', (tester) async {
      final (world, id) = await openList(tester);
      world.nudges.sendFailure = NudgeProblem.cancelled;
      await world.events.cancelAs(id, jordan.id);
      await tapNudge(tester, 'Alex');
      expect(find.text(strings.nudgeCancelled('Alex')), findsOneWidget);
      expect(nudgeOf(tester, 'Alex').state, NudgeButtonState.ready);

      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(onGuests(find.text(strings.eventWhoWasComing)), findsOneWidget);
      expect(onGuests(find.byType(NudgeButton)), findsNothing);
    });

    for (final problem in [
      NudgeProblem.notFound,
      NudgeProblem.refused,
      NudgeProblem.off,
    ]) {
      testWidgets('${problem.name}: says something changed, with Retry', (
        tester,
      ) async {
        final (world, _) = await openList(tester);
        world.nudges.sendFailure = problem;
        await tapNudge(tester, 'Alex');
        expect(find.text(strings.nudgeOutOfDate('Alex')), findsOneWidget);
        expect(find.text(strings.toastRetry), findsOneWidget);
        expect(nudgeOf(tester, 'Alex').state, NudgeButtonState.ready);
      });
    }
  });
}
