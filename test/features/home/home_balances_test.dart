// Home's Balances (MvpHome, MvpHomeOffline; Sprint 10): under Coming up,
// the heading with Settle up, then a row per balance with Pay or Nudge;
// both rows for a person owed both ways; at most three; none with nothing
// owed; a failed or slow money read leaves Home as it is; offline, Pay and
// Nudge are off; live changes; and Reduce Motion. On fake repositories
// through the real app.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/events/no_plans_state.dart';
import 'package:rounds/features/home/home_balances.dart';
import 'package:rounds/features/home/up_next_card.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/money_tab/money_screen.dart';

import '../../support/fake_money_repository.dart';
import '../../support/app_harness.dart';
import '../../support/fake_online_status.dart';
import '../../support/router_path.dart';
import 'home_balances_kit.dart';
import 'home_support.dart';

/// Whether the button labelled [label] in [row] can be tapped.
bool tappable(WidgetTester tester, Finder row, String label) =>
    tester
        .widget<AppButton>(
          inRow(row, find.widgetWithText(AppButton, label)).first,
        )
        .onPressed !=
    null;

/// Pumps frame by frame until [finder] finds something: the frame it
/// first shows in.
Future<void> pumpUntilShown(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
    await tester.pump(AppDurations.durationStagger ~/ 4);
  }
  expect(finder, findsWidgets);
}

void main() {
  test('Home shows three balance rows at most', () {
    expect(homeBalancesShown, 3);
  });

  testWidgets('MvpHome: Balances under Coming up, "You owe Jordan · Cabin '
      'weekend · \$18 · Pay" then "Alex owes you · Pizza night · \$12 · '
      'Nudge"', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    await pumpHome(tester, world, money);

    expect(onHome(strings.homeBalancesHeading), findsOneWidget);
    expect(onHome(strings.homeBalancesSettleUp), findsOneWidget);
    expect(rowTitles(tester), ['You owe Jordan', 'Alex owes you']);
    final jordanRow = homeRow('You owe Jordan');
    expect(inRow(jordanRow, find.text('Cabin weekend')), findsOneWidget);
    expect(inRow(jordanRow, find.text(r'$18')), findsOneWidget);
    expect(inRow(jordanRow, find.text(strings.moneyTabPay)), findsWidgets);
    final alexRow = homeRow('Alex owes you');
    expect(inRow(alexRow, find.text('Pizza night')), findsOneWidget);
    expect(inRow(alexRow, find.text(r'$12')), findsOneWidget);
    expect(inRow(alexRow, find.byType(NudgeButton)), findsOneWidget);
    // Owed to you in mint, what you owe in the text colour.
    expect(tester.widget<BalanceRow>(alexRow).owedToYou, isTrue);
    expect(tester.widget<BalanceRow>(jordanRow).owedToYou, isFalse);
    // Under Coming up.
    expect(
      tester.getRect(onHome(strings.homeBalancesHeading)).top,
      greaterThan(tester.getRect(onHome(strings.homeComingUp)).bottom),
    );
  });

  testWidgets('Settle up opens the Money tab', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    await pumpHome(tester, world, money);

    await tester.ensureVisible(onHome(strings.homeBalancesSettleUp));
    await tester.tap(onHome(strings.homeBalancesSettleUp));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.money);
    expect(find.byType(MoneyScreen).hitTestable(), findsOneWidget);
  });

  testWidgets('Pay opens Settle up in Home and Nudge Owed to you in Home; '
      'the rows themselves open nothing', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    await pumpHome(tester, world, money);

    Future<void> tapThenBack(Finder target, String path) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(routerPath(tester), path);
      GoRouter.of(tester.element(find.byType(AppTabBar))).go(AppRoutes.home);
      await tester.pumpAndSettle();
    }

    await tapThenBack(
      inRow(
        homeRow('You owe Jordan'),
        find.widgetWithText(AppButton, strings.moneyTabPay),
      ).first,
      AppRoutes.settleOn(AppRoutes.home, jordan.id),
    );
    await tapThenBack(
      inRow(homeRow('Alex owes you'), find.byType(NudgeButton)),
      AppRoutes.owedOn(AppRoutes.home, alex.id),
    );
    // A row with a button is not itself tappable (ListRow README).
    for (final words in ['Cabin weekend', 'Pizza night']) {
      final row = words == 'Pizza night' ? 'Alex owes you' : 'You owe Jordan';
      await tester.ensureVisible(inRow(homeRow(row), find.text(words)));
      await tester.tap(
        inRow(homeRow(row), find.text(words)),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.home);
    }
    // The tab bar stays.
    expect(find.byType(AppTabBar), findsOneWidget);
  });

  testWidgets('Nudge opens Owed to you and sends nothing itself', (
    tester,
  ) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    await pumpHome(tester, world, money);

    final nudge = inRow(homeRow('Alex owes you'), find.byType(NudgeButton));
    await tester.ensureVisible(nudge);
    await tester.tap(nudge);
    await tester.pumpAndSettle();
    expect(money.nudged, isEmpty);
    expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.home, alex.id));
  });

  testWidgets('someone nudged in the last 24 hours reads Nudged, and it '
      'still opens Owed to you', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    money.nudgedAt[alex.id] = world.clock.now().toUtc().subtract(
      const Duration(hours: 3),
    );
    await pumpHome(tester, world, money);

    expect(
      tester
          .widget<NudgeButton>(
            inRow(homeRow('Alex owes you'), find.byType(NudgeButton)),
          )
          .state,
      NudgeButtonState.nudged,
    );
    final nudge = inRow(homeRow('Alex owes you'), find.byType(NudgeButton));
    await tester.ensureVisible(nudge);
    await tester.tap(nudge);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.home, alex.id));
    expect(money.nudged, isEmpty);
  });

  testWidgets('a person owed both ways has both rows: nothing is netted', (
    tester,
  ) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    money.split(
      id: 'wine',
      eventId: 'friendsgiving',
      eventTitle: 'Friendsgiving',
      payerId: sam.id,
      amountCents: 3000,
      note: 'Wine',
      people: [sam.id, jordan.id],
      createdAt: world.clock.now().toUtc(),
    );
    await pumpHome(tester, world, money);

    expect(rowTitles(tester), [
      'You owe Jordan',
      'Jordan owes you',
      'Alex owes you',
    ]);
    final owesYou = homeRow('Jordan owes you');
    expect(inRow(owesYou, find.text('Friendsgiving')), findsOneWidget);
    expect(inRow(owesYou, find.text(r'$15')), findsOneWidget);
    expect(inRow(homeRow('You owe Jordan'), find.text(r'$18')), findsOneWidget);
  });

  testWidgets('past three rows, Home shows what you owe first and leaves '
      'the rest to Settle up', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    for (final (i, payer) in [riley, alex].indexed) {
      money.split(
        id: 'tickets-$i',
        eventId: 'show',
        eventTitle: 'The show',
        payerId: payer.id,
        amountCents: 2000,
        note: 'Tickets',
        people: [payer.id, sam.id],
        createdAt: world.clock.now().toUtc(),
      );
    }
    await pumpHome(tester, world, money);

    final titles = rowTitles(tester);
    expect(titles, hasLength(homeBalancesShown));
    expect(titles, everyElement(startsWith('You owe')));
    expect(titles, containsAll(['You owe Jordan', 'You owe Riley']));
    expect(homeRow('Alex owes you'), findsNothing);
  });

  testWidgets('with nothing owed either way, Balances isn\'t there', (
    tester,
  ) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    await money.markPaid(
      jordan.id,
      BalanceSide.youOwe,
      MoneyScope.group(seedGroup),
    );
    await money.markPaid(
      alex.id,
      BalanceSide.owedToYou,
      MoneyScope.group(seedGroup),
    );
    await pumpHome(tester, world, money);

    expect(find.byType(UpNextCard), findsOneWidget);
    expect(onHome(strings.homeBalancesHeading), findsNothing);
    expect(find.byType(BalanceRow), findsNothing);
  });

  testWidgets('a failed money read leaves Balances out, not Home; a pull '
      'down reads it again', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world)..failure = MoneyFailureKind.offline;
    seedMvpHome(money, world);
    await pumpHome(tester, world, money);

    expect(find.byType(UpNextCard), findsOneWidget);
    expect(onHome(strings.homeComingUp), findsOneWidget);
    expect(onHome(strings.homeLoadFailedTitle), findsNothing);
    expect(onHome(strings.homeBalancesHeading), findsNothing);

    money.failure = null;
    await tester.fling(
      find.byType(CustomScrollView).first,
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(rowTitles(tester), ['You owe Jordan', 'Alex owes you']);
  });

  testWidgets('while the money read runs, Home shows without Balances, '
      'then they unfold under Coming up', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world)..readHold = Completer<void>();
    seedMvpHome(money, world);
    await pumpHome(tester, world, money);

    expect(find.byType(UpNextCard), findsOneWidget);
    expect(onHome(strings.homeBalancesHeading), findsNothing);
    expect(find.byType(SkeletonBlock), findsNothing);

    money.readHold!.complete();
    await pumpUntilShown(tester, onHome(strings.homeBalancesHeading));
    await tester.pump(AppDurations.durationFast ~/ 2);
    final room = tester
        .widgetList<Align>(
          find.ancestor(
            of: onHome(strings.homeBalancesHeading),
            matching: find.byType(Align),
          ),
        )
        .where((a) => a.heightFactor != null)
        .first;
    expect(room.heightFactor, lessThan(1));
    await tester.pumpAndSettle();
    expect(rowTitles(tester), ['You owe Jordan', 'Alex owes you']);
  });

  testWidgets('MvpHomeOffline: Pay and Nudge are off, and come back with '
      'the connection', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    seedMvpHome(money, world);
    final online = FakeOnlineStatus(online: false);
    await pumpHome(tester, world, money, online: online);

    final jordanRow = homeRow('You owe Jordan');
    expect(tappable(tester, jordanRow, strings.moneyTabPay), isFalse);
    final nudge = inRow(homeRow('Alex owes you'), find.byType(NudgeButton));
    expect(tester.widget<NudgeButton>(nudge).onPressed, isNull);
    expect(money.nudged, isEmpty);

    online.online = true;
    await tester.pumpAndSettle();
    expect(tappable(tester, jordanRow, strings.moneyTabPay), isTrue);
    expect(tester.widget<NudgeButton>(nudge).onPressed, isNotNull);
  });

  testWidgets('live: a friend\'s new cost lands in Balances, and a paid one '
      'leaves, without a pull down', (tester) async {
    final world = balancesWorld();
    final money = moneyOf(world);
    await pumpHome(tester, world, money);
    expect(onHome(strings.homeBalancesHeading), findsNothing);

    seedMvpHome(money, world);
    money.emitChange();
    await tester.pumpAndSettle();
    expect(rowTitles(tester), ['You owe Jordan', 'Alex owes you']);

    await money.markPaid(
      jordan.id,
      BalanceSide.youOwe,
      MoneyScope.group(seedGroup),
    );
    money.emitChange();
    await tester.pumpAndSettle();
    expect(rowTitles(tester), ['Alex owes you']);

    // The last balance cleared: Balances folds away with its last row
    // still in it, not empty.
    await money.markPaid(
      alex.id,
      BalanceSide.owedToYou,
      MoneyScope.group(seedGroup),
    );
    money.emitChange();
    await tester.pump();
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(onHome(strings.homeBalancesHeading), findsOneWidget);
    expect(onHome('Alex owes you'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(onHome(strings.homeBalancesHeading), findsNothing);
  });

  testWidgets('with Reduce Motion on, Balances crossfades in at its full '
      'height', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final world = balancesWorld();
    final money = moneyOf(world);
    await pumpHome(tester, world, money);

    seedMvpHome(money, world);
    money.emitChange();
    await pumpUntilShown(tester, onHome(strings.homeBalancesHeading));
    await tester.pump(AppDurations.durationFast ~/ 2);
    final heading = onHome(strings.homeBalancesHeading);
    expect(heading, findsOneWidget);
    final room = tester
        .widgetList<Align>(
          find.ancestor(of: heading, matching: find.byType(Align)),
        )
        .where((a) => a.heightFactor != null)
        .first;
    expect(room.heightFactor, 1);
    final fade = tester
        .widgetList<Opacity>(
          find.ancestor(of: heading, matching: find.byType(Opacity)),
        )
        .first;
    expect(fade.opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('every event over: No plans yet, then Balances under it for '
      'what is still owed', (tester) async {
    final world = balancesWorld(allOver: true);
    final money = moneyOf(world);
    seedMvpHome(money, world);
    await pumpHome(tester, world, money);

    expect(find.byType(NoPlansState), findsOneWidget);
    expect(rowTitles(tester), ['You owe Jordan', 'Alex owes you']);
    expect(
      tester.getRect(onHome(strings.homeBalancesHeading)).top,
      greaterThan(tester.getRect(find.byType(NoPlansState)).bottom),
    );
  });
}
