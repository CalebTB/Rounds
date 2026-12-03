// Owed to you (MvpOwed, MvpOwedNudged): what Alex owes Sam, Nudge once a
// day, Mark as paid with the Paid state and Undo, and its offline state.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_repository.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_online_status.dart';
import '../../support/router_path.dart';
import 'settle_test_kit.dart';

void main() {
  testWidgets('MvpOwed: what Alex owes you, the share, Nudge, Mark as paid '
      'and the line', (tester) async {
    await openSettle(tester, owed: true);

    expect(topBarText(strings.tabMoney), findsOneWidget);
    expect(onBalance(find.text('Alex owes you')), findsOneWidget);
    expect(onBalance(find.text(r'$12')), findsNWidgets(2));
    expect(onBalance(find.text('Pizza')), findsOneWidget);
    expect(
      onBalance(find.text(r'Pizza night · $48 split 4 ways')),
      findsOneWidget,
    );
    expect(button('Nudge Alex'), findsOneWidget);
    expect(tappable(tester, 'Nudge Alex'), isTrue);
    expect(tappable(tester, strings.settleMarkPaid), isTrue);
    expect(
      onBalance(
        find.text(
          'A nudge sends Alex one reminder. You can nudge again tomorrow. '
          'Mark it paid if Alex already paid you.',
        ),
      ),
      findsOneWidget,
    );
    // What Sam owes Jordan is Settle up's.
    expect(onBalance(find.text('Cabin + groceries')), findsNothing);
  });

  testWidgets('MvpOwedNudged: Nudge sends one, says so, and reads Nudged '
      'today', (tester) async {
    final money = await openSettle(tester, owed: true);

    await tapButton(tester, 'Nudge Alex');
    await seeToast(tester, 'Nudge sent to Alex');
    expect(money.nudged, [alex.id]);
    expect(button(strings.owedNudgedToday), findsOneWidget);
    expect(tappable(tester, strings.owedNudgedToday), isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('nudged within the day before it opened: Nudged today', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(
      auth,
    )..nudgedAt[alex.id] = testToday.toUtc().subtract(const Duration(hours: 3));
    await openSettle(tester, money: money, owed: true);

    expect(button(strings.owedNudgedToday), findsOneWidget);
    expect(onBalance(find.text('Nudge Alex')), findsNothing);
  });

  testWidgets('a second nudge the same day is refused and reads Nudged today', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth);
    await openSettle(tester, money: money, owed: true);
    // Nudged from another phone since this one read it.
    money.nudgedAt[alex.id] = testToday.toUtc();

    await tapButton(tester, 'Nudge Alex');
    await tester.pumpAndSettle();
    expect(money.nudged, isEmpty);
    expect(button(strings.owedNudgedToday), findsOneWidget);
    expect(find.text(strings.nudgeFailed('Alex')), findsNothing);
  });

  testWidgets('a nudge that fails says so with Retry', (tester) async {
    final money = await openSettle(tester, owed: true);
    money.failure = MoneyFailureKind.offline;

    await tapButton(tester, 'Nudge Alex');
    await seeToast(tester, strings.nudgeFailed('Alex'));
    expect(button('Nudge Alex'), findsOneWidget);

    money.failure = null;
    await tester.tap(find.text(strings.errorStateRetry));
    await tester.pumpAndSettle();
    expect(money.nudged, [alex.id]);
  });

  testWidgets('Mark as paid: the Paid state worded for this side, and Undo', (
    tester,
  ) async {
    final money = await openSettle(tester, owed: true);

    await tapButton(tester, strings.settleMarkPaid);
    await tester.pumpAndSettle();
    expect(money.marks.single.side, BalanceSide.owedToYou);
    expect(money.marks.single.personId, alex.id);
    expect(onBalance(find.text('You and Alex are all square')), findsOneWidget);
    expect(
      onBalance(
        find.text(
          r'$12 from Alex for Pizza night, marked paid just now. Alex has '
          'been told.',
        ),
      ),
      findsOneWidget,
    );

    await tapButton(tester, strings.settleUndo);
    await tester.pumpAndSettle();
    expect(money.undone, hasLength(1));
    expect(onBalance(find.text('Alex owes you')), findsOneWidget);
  });

  testWidgets('still owing them on another cost: not all square', (
    tester,
  ) async {
    final auth = FakeAuth.signedInAs(sam);
    final money = boardsMoney(auth);
    money.split(
      id: 'tickets',
      eventId: 'ev-show',
      eventTitle: 'The show',
      payerId: alex.id,
      amountCents: 3000,
      note: 'Tickets',
      people: [alex.id, sam.id],
    );
    await openSettle(tester, money: money, owed: true);

    await tapButton(tester, strings.settleMarkPaid);
    await tester.pumpAndSettle();
    expect(
      onBalance(find.text('Alex doesn’t owe you anything now')),
      findsOneWidget,
    );
  });

  testWidgets('a share opens its Expense screen inside the tab', (
    tester,
  ) async {
    await openSettle(tester, owed: true);

    await tester.tap(onBalance(find.text('Pizza')));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.expenseOn(AppRoutes.money, 'pizza'));
    // Its back names where it goes: Owed to you.
    expect(topBarText(strings.expenseScreenBackOwed), findsOneWidget);
  });

  testWidgets('from Crew, back reads Crew and a share opens nothing', (
    tester,
  ) async {
    await openSettle(tester, owed: true, tab: AppRoutes.crew);

    expect(topBarText(strings.tabCrew), findsOneWidget);
    await tester.tap(onBalance(find.text('Pizza')));
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.crew, alex.id));
  });

  testWidgets('offline: the banner, and Nudge and Mark as paid are off', (
    tester,
  ) async {
    final online = FakeOnlineStatus(online: false);
    final money = await openSettle(tester, owed: true, online: online);

    expect(onBalance(find.byType(OfflineBanner)), findsOneWidget);
    expect(onBalance(find.text(strings.owedOfflineDetail)), findsOneWidget);
    expect(tappable(tester, 'Nudge Alex'), isFalse);
    expect(tappable(tester, strings.settleMarkPaid), isFalse);
    await tester.tap(button('Nudge Alex'), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(money.nudged, isEmpty);

    // Back online, they come back.
    online.online = true;
    await tester.pumpAndSettle();
    expect(tappable(tester, 'Nudge Alex'), isTrue);
  });

  testWidgets('a slow nudge shows the loader on the button', (tester) async {
    final money = await openSettle(tester, owed: true);
    money.hold = Completer<void>();

    await tapButton(tester, 'Nudge Alex');
    await tester.pump();
    expect(tester.widget<AppButton>(button('Nudge Alex')).loading, isTrue);
    money.hold!.complete();
    money.hold = null;
    await tester.pumpAndSettle();
    expect(button(strings.owedNudgedToday), findsOneWidget);
  });
}
