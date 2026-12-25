// The Money tab (MvpMoney, MvpMoneyEmpty, MvpMoneySquare): the two
// totals, You owe with Pay, Owed to you with Nudge, which sends at once,
// each row opening its balance, then Activity; no
// costs yet, all square; loading, couldn't load, offline, live, and
// Motions 6 and 16 as they land on the tab, with Reduce Motion (Sprint
// 10).
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_failure.dart';
import 'package:rounds/features/money_tab/activity_row.dart';
import 'package:rounds/features/money_tab/all_square_card.dart';
import 'package:rounds/features/money_tab/money_totals.dart';

import '../../support/fake_money_repository.dart';
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_online_status.dart';
import '../../support/router_path.dart';
import 'money_test_kit.dart';

Finder activityRow(String note) =>
    onMoney(find.widgetWithText(ActivityRow, note));

Finder inRow(Finder row, Finder finder) =>
    find.descendant(of: row, matching: finder);

Future<HeldMoney> pumpSam(
  WidgetTester tester, {
  void Function(HeldMoney money)? seed,
  FakeOnlineStatus? online,
}) async {
  final auth = FakeAuth.signedInAs(sam);
  final money = moneyFor(() => auth.current?.id);
  (seed ?? seedMvpMoney)(money);
  await pumpApp(tester, auth: auth, money: money, online: online);
  await openMoney(tester);
  return money;
}

/// Pumps frame by frame until [finder] finds something.
Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
    await tester.pump(AppDurations.durationStagger ~/ 4);
  }
  expect(finder, findsWidgets);
}

void main() {
  group('MvpMoney', () {
    testWidgets('the totals, You owe with Pay, Owed to you with Nudge, then '
        'Activity, newest first', (tester) async {
      await pumpSam(tester);

      final totals = onMoney(find.byType(MoneyTotals));
      expect(inRow(totals, find.text(r'$18')), findsOneWidget);
      expect(inRow(totals, find.text(r'$12')), findsOneWidget);
      expect(
        inRow(totals, find.text(strings.moneyTabYouOweTotal)),
        findsOneWidget,
      );
      expect(
        inRow(totals, find.text(strings.moneyTabOwedTotal)),
        findsOneWidget,
      );

      expect(
        onMoney(find.text(strings.moneyTabYouOweHeading.toUpperCase())),
        findsOneWidget,
      );
      expect(
        onMoney(find.text(strings.moneyTabOwedHeading.toUpperCase())),
        findsOneWidget,
      );

      final jordanRow = balanceRow('Jordan');
      expect(inRow(jordanRow, find.text('Cabin weekend')), findsOneWidget);
      expect(inRow(jordanRow, find.text(r'$18')), findsOneWidget);
      final pay = tester.widget<AppButton>(
        inRow(jordanRow, find.widgetWithText(AppButton, strings.moneyTabPay)),
      );
      expect(pay.tone, AppButtonTone.accent);
      expect(pay.onPressed, isNotNull);

      final alexRow = balanceRow('Alex');
      expect(inRow(alexRow, find.text('Pizza night')), findsOneWidget);
      expect(inRow(alexRow, find.byType(NudgeButton)), findsOneWidget);
      final amount = tester.widget<Text>(inRow(alexRow, find.text(r'$12')));
      expect(amount.style?.color, AppColors.light.mintInk);

      expect(
        onMoney(find.text(strings.moneyTabActivityHeading)),
        findsOneWidget,
      );
      final notes = [
        for (final row in tester.widgetList<ActivityRow>(
          onMoney(find.byType(ActivityRow)),
        ))
          row.note,
      ];
      expect(notes, ['Cabin + groceries', 'Pizza', 'Groceries']);
      expect(
        inRow(
          activityRow('Cabin + groceries'),
          find.text(strings.moneyTabActivityYouOwe(r'$18')),
        ),
        findsOneWidget,
      );
      expect(
        inRow(
          activityRow('Cabin + groceries'),
          find.text(strings.moneyTabActivityDetail('Cabin weekend', r'$108')),
        ),
        findsOneWidget,
      );
      expect(
        inRow(
          activityRow('Pizza'),
          find.text(strings.moneyTabActivityOwes('Alex', r'$12')),
        ),
        findsOneWidget,
      );
      expect(
        inRow(
          activityRow('Groceries'),
          find.text(strings.moneyTabActivityPaid),
        ),
        findsOneWidget,
      );
      expect(find.text(r'Sam owes $12'), findsNothing);
    });

    testWidgets('a cost you paid that several still owe on counts them', (
      tester,
    ) async {
      await pumpSam(
        tester,
        seed: (money) => money.split(
          id: 'bbq',
          eventId: 'bbq',
          eventTitle: 'BBQ',
          payerId: sam.id,
          amountCents: 6400,
          note: 'Meat',
          people: [sam.id, alex.id, riley.id, casey.id],
        ),
      );
      expect(
        inRow(
          activityRow('Meat'),
          find.text(strings.moneyTabActivityOweCount(3, r'$48')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('Pay opens Settle up; a tap on a balance row opens Settle up '
        'or Owed to you; a cost opens its Expense screen; "+" opens '
        'Add expense', (tester) async {
      await pumpSam(tester);

      await tester.tap(
        inRow(balanceRow('Jordan'), find.text(strings.moneyTabPay)).first,
      );
      await tester.pumpAndSettle();
      expect(
        routerPath(tester),
        AppRoutes.settleOn(AppRoutes.money, jordan.id),
      );

      // The row opens the balance (Caleb, Dec 24).
      await goTo(tester, AppRoutes.money);
      await tester.tap(inRow(balanceRow('Jordan'), find.text('Cabin weekend')));
      await tester.pumpAndSettle();
      expect(
        routerPath(tester),
        AppRoutes.settleOn(AppRoutes.money, jordan.id),
      );

      await goTo(tester, AppRoutes.money);
      await tester.tap(inRow(balanceRow('Alex'), find.text('Pizza night')));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.money, alex.id));

      await goTo(tester, AppRoutes.money);
      await tester.tap(onMoney(find.text('Groceries')));
      await tester.pumpAndSettle();
      expect(
        routerPath(tester),
        AppRoutes.expenseOn(AppRoutes.money, 'groceries'),
      );

      await goTo(tester, AppRoutes.money);
      await tester.tap(find.bySemanticsLabel(strings.moneyTabAddExpense));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.newExpense());
    });

    testWidgets('Nudge sends at once, staying on the tab, and reads Nudged; '
        'a double tap sends one and opens nothing', (tester) async {
      final money = await pumpSam(tester);
      final hold = money.hold = Completer<void>();
      final nudge = inRow(balanceRow('Alex'), find.byType(NudgeButton));
      await tester.tap(nudge);
      await tester.pump();
      expect(tester.widget<NudgeButton>(nudge).state, NudgeButtonState.sending);
      await tester.tap(nudge);
      await tester.pump();
      expect(routerPath(tester), AppRoutes.money);

      money.hold = null;
      hold.complete();
      await tester.pumpAndSettle();
      expect(money.nudged, [alex.id]);
      expect(tester.widget<NudgeButton>(nudge).state, NudgeButtonState.nudged);
      expect(routerPath(tester), AppRoutes.money);

      // Owed to you knows it too: one a day.
      await tester.tap(inRow(balanceRow('Alex'), find.text('Pizza night')));
      await tester.pumpAndSettle();
      expect(find.text(strings.owedNudgedToday), findsWidgets);
    });

    testWidgets('a nudge the server refuses as a second one today reads '
        'Nudged', (tester) async {
      final money = await pumpSam(tester);
      money.failure = MoneyFailureKind.nudgeTooSoon;
      final nudge = inRow(balanceRow('Alex'), find.byType(NudgeButton));
      await tester.tap(nudge);
      await tester.pumpAndSettle();
      expect(money.nudged, isEmpty);
      expect(tester.widget<NudgeButton>(nudge).state, NudgeButtonState.nudged);
    });

    testWidgets('a nudge that fails says so, and Retry sends it', (
      tester,
    ) async {
      final money = await pumpSam(tester);
      money.failure = MoneyFailureKind.offline;
      final nudge = inRow(balanceRow('Alex'), find.byType(NudgeButton));
      await tester.tap(nudge);
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      await tester.pump(AppDurations.durationBase);
      expect(find.text(strings.nudgeFailed('Alex')), findsOneWidget);
      expect(tester.widget<NudgeButton>(nudge).state, NudgeButtonState.ready);

      money.failure = null;
      await tester.tap(find.text(strings.toastRetry).first);
      await tester.pumpAndSettle();
      expect(money.nudged, [alex.id]);
      expect(tester.widget<NudgeButton>(nudge).state, NudgeButtonState.nudged);
    });

    testWidgets('someone nudged in the last 24 hours reads Nudged, and it '
        'still opens Owed to you, where Mark as paid is', (tester) async {
      final money = await pumpSam(
        tester,
        seed: (money) {
          seedMvpMoney(money);
          money.nudgedAt[alex.id] = testToday
              .subtract(const Duration(hours: 3))
              .toUtc();
        },
      );
      expect(
        tester
            .widget<NudgeButton>(
              inRow(balanceRow('Alex'), find.byType(NudgeButton)),
            )
            .state,
        NudgeButtonState.nudged,
      );
      await tester.tap(inRow(balanceRow('Alex'), find.byType(NudgeButton)));
      await tester.pumpAndSettle();
      expect(money.nudged, isEmpty);
      expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.money, alex.id));
    });

    testWidgets('offline, the banner shows and Pay and Nudge are off', (
      tester,
    ) async {
      final online = FakeOnlineStatus(online: false);
      final money = await pumpSam(tester, online: online);

      expect(onMoney(find.byType(OfflineBanner)), findsOneWidget);
      expect(
        tester
            .widget<AppButton>(
              inRow(
                balanceRow('Jordan'),
                find.widgetWithText(AppButton, strings.moneyTabPay),
              ),
            )
            .onPressed,
        isNull,
      );
      final nudge = inRow(balanceRow('Alex'), find.byType(NudgeButton));
      expect(tester.widget<NudgeButton>(nudge).onPressed, isNull);
      // Off, so a tap on it, or on its row, goes nowhere.
      await tester.tap(nudge, warnIfMissed: false);
      await tester.tap(
        inRow(balanceRow('Alex'), find.text('Pizza night')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.money);
      expect(money.nudged, isEmpty);

      online.online = true;
      await tester.pumpAndSettle();
      expect(tester.widget<NudgeButton>(nudge).onPressed, isNotNull);
    });
  });

  group('MvpMoneyEmpty', () {
    testWidgets('no costs yet: the empty state, whose button opens Add '
        'expense', (tester) async {
      await pumpSam(tester, seed: (_) {});
      expect(onMoney(find.text(strings.moneyTabEmptyTitle)), findsOneWidget);
      expect(
        onMoney(find.text(strings.moneyTabEmptyMessage(AppConfig.appName))),
        findsOneWidget,
      );
      expect(onMoney(find.byType(MoneyTotals)), findsNothing);
      await tester.tap(onMoney(find.text(strings.moneyTabEmptyAction)).first);
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.newExpense());
    });
  });

  group('MvpMoneySquare', () {
    testWidgets('costs but nothing owed: All square in the totals\' place, '
        'then Activity', (tester) async {
      await pumpSam(
        tester,
        seed: (money) => money.put(
          paidBy(
            money.split(
              id: 'groceries',
              eventId: 'friendsgiving',
              eventTitle: 'Friendsgiving',
              payerId: jordan.id,
              amountCents: 9600,
              note: 'Groceries',
              people: [jordan.id, sam.id],
            ),
            sam.id,
          ),
        ),
      );
      expect(onMoney(find.text(strings.moneyTabSquareTitle)), findsOneWidget);
      expect(onMoney(find.text(strings.moneyTabSquareMessage)), findsOneWidget);
      expect(onMoney(find.byType(MoneyTotals)), findsNothing);
      expect(
        onMoney(find.text(strings.moneyTabYouOweHeading.toUpperCase())),
        findsNothing,
      );
      expect(onMoney(find.text('Groceries')), findsOneWidget);
    });
  });

  group('loading and failing', () {
    testWidgets('the first load shows the skeleton', (tester) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyFor(() => auth.current?.id)..readHold = Completer();
      seedMvpMoney(money);
      await pumpApp(tester, auth: auth, money: money);
      await openMoney(tester, settle: false);
      await tester.pump(LoadingTiming.quietFor + AppDurations.durationFast);
      expect(onMoney(find.byType(SkeletonList)), findsWidgets);
      money.readHold!.complete();
      await tester.pumpAndSettle();
      expect(balanceRow('Jordan'), findsOneWidget);
    });

    testWidgets('a failed load says so, and Try again loads it', (
      tester,
    ) async {
      final auth = FakeAuth.signedInAs(sam);
      final money = moneyFor(() => auth.current?.id)
        ..failure = MoneyFailureKind.offline;
      seedMvpMoney(money);
      await pumpApp(tester, auth: auth, money: money);
      await openMoney(tester);
      expect(
        onMoney(find.text(strings.moneyTabLoadFailedTitle)),
        findsOneWidget,
      );
      money.failure = null;
      await tester.tap(onMoney(find.byType(AppButton)).first);
      await tester.pumpAndSettle();
      expect(balanceRow('Jordan'), findsOneWidget);
    });

    testWidgets('pull down reads it again', (tester) async {
      final money = await pumpSam(tester);
      final before = money.overviewReads;
      await tester.fling(
        onMoney(find.byType(CustomScrollView)).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(money.overviewReads, greaterThan(before));
    });
  });

  group('live, with Motions 16 and 6', () {
    testWidgets('a friend\'s new cost lands in Owed to you and Activity, '
        'and the total rolls (Motion 16)', (tester) async {
      final money = await pumpSam(tester);
      money.split(
        id: 'wine',
        eventId: 'friendsgiving',
        eventTitle: 'Friendsgiving',
        payerId: sam.id,
        amountCents: 3000,
        note: 'Wine',
        people: [sam.id, riley.id],
        createdAt: testToday.toUtc(),
      );
      money.emitChange();
      await tester.pump();
      await tester.pump();
      // The new row starts folded and opens.
      await pumpUntil(tester, balanceRow('Riley'));
      final room = tester
          .widgetList<Align>(
            find.ancestor(
              of: balanceRow('Riley'),
              matching: find.byType(Align),
            ),
          )
          .where((a) => a.heightFactor != null)
          .first;
      expect(room.heightFactor, lessThan(1));
      expect(balanceRow('Riley'), findsOneWidget);
      await tester.pumpAndSettle();
      expect(inRow(balanceRow('Riley'), find.text(r'$15')), findsOneWidget);
      expect(
        tester
            .widget<ActivityRow>(onMoney(find.byType(ActivityRow)).first)
            .note,
        'Wine',
      );
      expect(
        inRow(onMoney(find.byType(MoneyTotals)), find.text(r'$27')),
        findsOneWidget,
      );
    });

    testWidgets('paying the last thing you owe, and being paid, ends on All '
        'square (Motion 6)', (tester) async {
      final money = await pumpSam(tester);
      await money.markPaid(
        jordan.id,
        BalanceSide.youOwe,
        MoneyScope.group(seedGroup),
      );
      money.emitChange();
      await tester.pumpAndSettle();
      expect(balanceRow('Jordan'), findsNothing);
      expect(
        inRow(
          activityRow('Cabin + groceries'),
          find.text(strings.moneyTabActivityPaid),
        ),
        findsOneWidget,
      );
      expect(onMoney(find.text(strings.moneyTabSquareTitle)), findsNothing);

      await money.markPaid(
        alex.id,
        BalanceSide.owedToYou,
        MoneyScope.group(seedGroup),
      );
      money.emitChange();
      await pumpUntil(tester, onMoney(find.byType(AllSquareCard)));
      // The tick waits for the totals to roll, then pops in.
      final scales = tester
          .widgetList<Transform>(
            find.ancestor(
              of: find.descendant(
                of: onMoney(find.byType(AllSquareCard)),
                matching: find.byType(AppIcon),
              ),
              matching: find.byType(Transform),
            ),
          )
          .map((t) => t.transform.storage[0]);
      expect(scales.any((scale) => scale < 1), isTrue);
      await tester.pumpAndSettle();
      expect(onMoney(find.text(strings.moneyTabSquareTitle)), findsOneWidget);
      expect(onMoney(find.byType(MoneyTotals)), findsNothing);
      expect(balanceRow('Alex'), findsNothing);
    });

    testWidgets('with Reduce Motion on, a new row crossfades in at its full '
        'height', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      final money = await pumpSam(tester);
      money.split(
        id: 'wine',
        eventId: 'friendsgiving',
        eventTitle: 'Friendsgiving',
        payerId: sam.id,
        amountCents: 3000,
        note: 'Wine',
        people: [sam.id, riley.id],
        createdAt: testToday.toUtc(),
      );
      money.emitChange();
      await pumpUntil(tester, balanceRow('Riley'));
      await tester.pump(AppDurations.durationFast ~/ 2);
      final row = balanceRow('Riley');
      expect(row, findsOneWidget);
      final room = tester
          .widgetList<Align>(
            find.ancestor(of: row, matching: find.byType(Align)),
          )
          .where((a) => a.heightFactor != null)
          .first;
      expect(room.heightFactor, 1);
      final fade = tester
          .widgetList<Opacity>(
            find.ancestor(of: row, matching: find.byType(Opacity)),
          )
          .first;
      expect(fade.opacity, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('the semantics of a row say who and how much', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpSam(tester);
    expect(
      find.bySemanticsLabel(
        RegExp(strings.moneyTabRowYouOwe('Jordan', r'\$18')),
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
