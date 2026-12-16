// Who hasn't (nudges-1, Part B; V2NudgeEvent, V2NudgeWho, V2NudgeSent and
// Motion 32): the host's Waiting on button, the three lists, Nudge all and
// what it says when it can't nudge.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/waiting/event_waiting.dart';
import 'package:rounds/features/waiting/nudged_tick.dart';
import 'package:rounds/features/waiting/waiting_button.dart';
import 'package:rounds/features/waiting/waiting_failure.dart';
import 'package:rounds/features/waiting/who_hasnt_screen.dart';

import '../../board_shots/event_board.dart';
import '../../support/app_harness.dart';
import '../event/event_test_kit.dart' show noonInCentral;
import 'waiting_kit.dart';

final _sam = testPeople[0];
final _jordan = testPeople[1];

/// Friendsgiving as [me], Jordan hosting, waiting on [waiting].
Future<FriendsgivingBoard> openEventAs(
  WidgetTester tester, {
  TestPerson? me,
  EventWaiting? waiting,
}) async {
  final board = FriendsgivingBoard(me: me ?? _jordan);
  board.waiting.put(board.id, waiting ?? friendsgivingWaiting());
  await board.open(tester);
  return board;
}

/// Opens Who hasn't from the event page's Waiting on button.
Future<void> openWho(WidgetTester tester) async {
  final button = find.byType(WaitingButton);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Finder get nudgeAll =>
    find.widgetWithText(AppButton, strings.nudgeAllButton(4));

Finder get nudgedToday => find.widgetWithText(AppButton, strings.nudgeAllDone);

/// Waits for [message]'s toast to have come in, checks it is there, then
/// lets everything settle: a confirm toast goes again by itself.
Future<void> seeToast(WidgetTester tester, String message) async {
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
  expect(find.text(message), findsOneWidget);
  await tester.pumpAndSettle();
}

/// The ticks showing on the tiles.
int ticksShown(WidgetTester tester) => tester
    .widgetList<NudgedTick>(find.byType(NudgedTick))
    .where((tick) => tick.shown)
    .length;

void main() {
  group('the event page', () {
    testWidgets('the host sees Waiting on 4 beside the faces', (tester) async {
      await openEventAs(tester);
      expect(find.text(strings.waitingButton(4)), findsOneWidget);
    });

    testWidgets('a guest sees no Waiting on, nor the host with nobody '
        'waiting', (tester) async {
      await openEventAs(tester, me: _sam);
      expect(find.byType(WaitingButton), findsNothing);
    });

    testWidgets('nor the host with nobody waiting', (tester) async {
      await openEventAs(tester, waiting: const EventWaiting());
      expect(find.byType(WaitingButton), findsNothing);
    });
  });

  group('Who hasn\'t', () {
    testWidgets('lists who hasn\'t answered, paid or claimed something, '
        'with how long ago, what they owe or nothing claimed', (tester) async {
      await openEventAs(tester);
      await openWho(tester);

      expect(find.byType(WhoHasntScreen), findsOneWidget);
      expect(find.text(strings.waitingTitle), findsOneWidget);
      expect(find.text(strings.waitingCount(4)), findsOneWidget);
      for (final heading in [
        strings.waitingAnswerSection(1),
        strings.waitingPaySection(2),
        strings.waitingBringSection(2),
      ]) {
        expect(find.text(heading.toUpperCase()), findsOneWidget);
      }
      expect(find.text(strings.waitingAsked(5)), findsOneWidget);
      expect(find.text(r'$16.00'), findsNWidgets(2));
      expect(find.text(strings.waitingNothingClaimed), findsNWidgets(2));
      expect(find.text('Sam'), findsNWidgets(2));
      expect(nudgeAll, findsOneWidget);
    });

    testWidgets('Nudge all nudges everyone once, ticks each tile, and says '
        'Nudged today with how many got a push', (tester) async {
      final board = await openEventAs(tester);
      await openWho(tester);
      expect(ticksShown(tester), 0);

      await tester.tap(nudgeAll);
      await tester.pumpAndSettle();

      expect(board.waiting.nudgedAll, [(eventId: board.id, asks: null)]);
      expect(nudgeAll, findsNothing);
      expect(nudgedToday, findsOneWidget);
      expect(find.text(strings.nudgeAllDoneLine(4)), findsOneWidget);
      expect(ticksShown(tester), 5);

      await tester.tap(nudgedToday, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(board.waiting.nudgedAll, hasLength(1));
    });

    testWidgets('reopened the same day it says Nudged today, with no '
        'ticks', (tester) async {
      await openEventAs(
        tester,
        waiting: friendsgivingWaiting(
          nudgedAt: noonInCentral.subtract(const Duration(hours: 1)),
        ),
      );
      await openWho(tester);

      expect(nudgeAll, findsNothing);
      expect(nudgedToday, findsOneWidget);
      expect(find.text(strings.nudgeAllDoneLine(4)), findsOneWidget);
      expect(ticksShown(tester), 0);
    });

    testWidgets('while it sends, the button says so and can\'t be pressed '
        'twice', (tester) async {
      final board = await openEventAs(tester);
      await openWho(tester);
      final hold = board.waiting.nudgeHold = Completer<void>();

      await tester.tap(nudgeAll);
      await tester.pump();
      expect(find.text(strings.nudgeAllSending), findsOneWidget);

      hold.complete();
      await tester.pumpAndSettle();
      expect(board.waiting.nudgedAll, hasLength(1));
    });

    testWidgets('pressed again elsewhere today, it says so and shows Nudged '
        'today', (tester) async {
      final board = await openEventAs(tester);
      await openWho(tester);
      board.waiting.put(
        board.id,
        friendsgivingWaiting(
          nudgedAt: noonInCentral.subtract(const Duration(hours: 1)),
        ),
      );

      await tester.tap(nudgeAll);
      await seeToast(tester, strings.nudgeAllTooSoon);

      expect(nudgedToday, findsOneWidget);
    });

    testWidgets('one that didn\'t get through says so, and Retry sends it '
        'again', (tester) async {
      final board = await openEventAs(tester);
      await openWho(tester);
      board.waiting.nudgeFailure = WaitingProblem.unreachable;

      await tester.tap(nudgeAll);
      await tester.pumpAndSettle();
      expect(find.text(strings.nudgeAllFailed), findsOneWidget);
      expect(nudgeAll, findsOneWidget);

      board.waiting.nudgeFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(board.waiting.nudgedAll, hasLength(1));
      expect(nudgedToday, findsOneWidget);
    });

    testWidgets('offline, Nudge all can\'t be pressed', (tester) async {
      final board = await openEventAs(tester);
      await openWho(tester);
      board.online.online = false;
      await tester.pumpAndSettle();

      await tester.tap(nudgeAll, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(board.waiting.nudgedAll, isEmpty);
    });

    testWidgets('once nobody is waiting it says so, with no Nudge all', (
      tester,
    ) async {
      final board = await openEventAs(tester);
      await openWho(tester);
      board.waiting.put(board.id, const EventWaiting());

      await tester.tap(nudgeAll);
      await seeToast(tester, strings.nudgeAllNobody);

      expect(find.text(strings.waitingNobody), findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('one that can\'t be read says so, and tries again', (
      tester,
    ) async {
      final board = FriendsgivingBoard(me: _jordan);
      board.waiting
        ..put(board.id, friendsgivingWaiting())
        ..readFailure = WaitingProblem.unreachable;
      await board.pump(tester);
      GoRouter.of(
        tester.element(find.byType(AppTabBar)),
      ).go(AppRoutes.waitingOn(AppRoutes.events, board.id));
      await tester.pumpAndSettle();

      expect(find.text(strings.eventLoadFailedTitle), findsOneWidget);
      board.waiting.readFailure = null;
      await tester.tap(find.text(strings.errorStateTryAgain));
      await tester.pumpAndSettle();
      expect(find.text(strings.waitingTitle), findsOneWidget);
    });

    testWidgets('as someone who doesn\'t host it, it offers the way back', (
      tester,
    ) async {
      final board = FriendsgivingBoard(me: _jordan);
      board.waiting.readFailure = WaitingProblem.notFound;
      await board.pump(tester);
      GoRouter.of(
        tester.element(find.byType(AppTabBar)),
      ).go(AppRoutes.waitingOn(AppRoutes.events, board.id));
      await tester.pumpAndSettle();

      expect(find.text(strings.eventNotFoundTitle), findsOneWidget);
      expect(find.text(strings.errorStateTryAgain), findsNothing);
    });
  });
}
