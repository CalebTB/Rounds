// The Expense screen (MvpExpense, MvpExpenseMine): who is in and who has
// paid; the payer's Nudge and lock line; the payer's Edit while nobody
// has paid; Nudge sending at once, its row opening Owed to you in the same tab; back naming where
// it goes; not found, couldn't load, offline
// and live (Sprint 10).
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/expense_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/money_failure.dart';

import '../../support/fake_money_repository.dart';
import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/fake_online_status.dart';
import '../../support/router_path.dart';
import '../money_tab/money_test_kit.dart';

Finder onExpense(Finder finder) =>
    find.descendant(of: find.byType(ExpenseScreen), matching: finder);

Finder personRow(String title) =>
    onExpense(find.widgetWithText(AppListRow, title));

Finder inRow(Finder row, Finder finder) =>
    find.descendant(of: row, matching: finder);

/// Jordan's groceries, split six ways, Sam's and Alex's shares paid.
void seedGroceries(HeldMoney money) {
  final groceries = money.split(
    id: 'groceries',
    eventId: 'friendsgiving',
    eventTitle: 'Friendsgiving',
    payerId: jordan.id,
    amountCents: 9600,
    note: 'Groceries',
    people: [jordan.id, sam.id, alex.id, riley.id, casey.id, morgan.id],
  );
  money.put(paidBy(paidBy(groceries, sam.id), alex.id));
}

/// Sam's pizza, split four ways, Alex's and Riley's shares paid.
void seedPizza(HeldMoney money, {bool anyPaid = true}) {
  final pizza = money.split(
    id: 'pizza',
    eventId: 'pizza-night',
    eventTitle: 'Pizza night',
    payerId: sam.id,
    amountCents: 4800,
    note: 'Pizza',
    people: [sam.id, alex.id, riley.id, casey.id],
  );
  if (anyPaid) money.put(paidBy(paidBy(pizza, alex.id), riley.id));
}

Future<HeldMoney> openExpense(
  WidgetTester tester,
  String id, {
  required void Function(HeldMoney money) seed,
  String tabRoot = AppRoutes.money,
  ExpenseBack? back,
  FakeOnlineStatus? online,
}) async {
  final auth = FakeAuth.signedInAs(sam);
  final money = moneyFor(() => auth.current?.id);
  seed(money);
  await pumpApp(tester, auth: auth, money: money, online: online);
  await goTo(tester, AppRoutes.expenseOn(tabRoot, id, back: back));
  return money;
}

void main() {
  group('MvpExpense', () {
    testWidgets('someone else paid: the amount, the split, who is in and '
        'who has paid, and only the payer can change it', (tester) async {
      await openExpense(tester, 'groceries', seed: seedGroceries);

      expect(onExpense(find.text(strings.tabMoney)), findsOneWidget);
      expect(onExpense(find.text('Groceries')), findsOneWidget);
      expect(
        onExpense(
          find.text(strings.expenseScreenDetail('Friendsgiving', 'Jordan')),
        ),
        findsOneWidget,
      );
      expect(onExpense(find.text(r'$96.00')), findsOneWidget);
      expect(
        onExpense(find.text(strings.expenseScreenSplit(6, r'$16.00'))),
        findsOneWidget,
      );
      expect(
        onExpense(find.text(strings.expenseScreenWhosIn.toUpperCase())),
        findsOneWidget,
      );
      final titles = [
        for (final row in tester.widgetList<AppListRow>(
          onExpense(find.byType(AppListRow)),
        ))
          row.title,
      ];
      expect(titles, [
        'Jordan',
        strings.expenseScreenYou,
        'Alex',
        'Riley',
        'Casey',
        'Morgan',
      ]);
      expect(
        inRow(personRow('Jordan'), find.text(strings.expenseScreenPaidForIt)),
        findsOneWidget,
      );
      expect(
        inRow(
          personRow(strings.expenseScreenYou),
          find.text(strings.expenseScreenPaid),
        ),
        findsOneWidget,
      );
      expect(
        inRow(personRow('Riley'), find.text(strings.expenseScreenOwes(r'$16'))),
        findsOneWidget,
      );
      expect(onExpense(find.byType(NudgeButton)), findsNothing);
      expect(
        onExpense(find.text(strings.expenseScreenOnlyPayer('Jordan'))),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(strings.expenseScreenEdit), findsNothing);
    });

    testWidgets('opened from an event page in Events, back reads the event', (
      tester,
    ) async {
      await openExpense(
        tester,
        'groceries',
        seed: seedGroceries,
        tabRoot: AppRoutes.events,
        back: ExpenseBack.event,
      );
      expect(onExpense(find.text('Friendsgiving')), findsOneWidget);
      expect(onExpense(find.text(strings.tabMoney)), findsNothing);
    });

    testWidgets('opened in Home from the bell or a push, back reads Home', (
      tester,
    ) async {
      await openExpense(
        tester,
        'groceries',
        seed: seedGroceries,
        tabRoot: AppRoutes.home,
      );
      expect(onExpense(find.text(strings.tabHome)), findsOneWidget);
      // The event's title is only the detail line, not the back button.
      expect(
        tester.widget<AppTopBar>(onExpense(find.byType(AppTopBar))).title,
        strings.tabHome,
      );
    });

    testWidgets('opened from Owed to you, back reads "Owed to you"', (
      tester,
    ) async {
      await openExpense(
        tester,
        'groceries',
        seed: seedGroceries,
        back: ExpenseBack.owed,
      );
      expect(
        tester.widget<AppTopBar>(onExpense(find.byType(AppTopBar))).title,
        strings.expenseScreenBackOwed,
      );
    });
  });

  group('MvpExpenseMine', () {
    testWidgets('you paid and friends have paid: Nudge on who still owes, '
        'and it can\'t be changed any more', (tester) async {
      final money = await openExpense(tester, 'pizza', seed: seedPizza);

      expect(
        onExpense(find.text(strings.expenseScreenDetailYou('Pizza night'))),
        findsOneWidget,
      );
      expect(onExpense(find.text(r'$48.00')), findsOneWidget);
      expect(
        inRow(
          personRow(strings.expenseScreenYou),
          find.text(strings.expenseScreenPaidForIt),
        ),
        findsOneWidget,
      );
      final caseyRow = personRow('Casey');
      expect(
        inRow(caseyRow, find.text(strings.expenseScreenOwes(r'$12'))),
        findsOneWidget,
      );
      expect(onExpense(find.byType(NudgeButton)), findsOneWidget);
      expect(inRow(caseyRow, find.byType(NudgeButton)), findsOneWidget);
      expect(
        onExpense(find.text(strings.expenseScreenLocked(2))),
        findsOneWidget,
      );
      expect(
        strings.expenseScreenLocked(2),
        'Two friends have paid, so this expense can’t be changed or deleted '
        'any more.',
      );
      expect(find.bySemanticsLabel(strings.expenseScreenEdit), findsNothing);

      // Nudge sends at once; its row opens Owed to you with them, in the
      // same tab.
      await tester.tap(inRow(caseyRow, find.byType(NudgeButton)));
      await tester.pumpAndSettle();
      expect(money.nudged, [casey.id]);
      expect(find.byType(NudgeButton), findsOneWidget);
      await tester.tap(
        inRow(caseyRow, find.text(strings.expenseScreenOwes(r'$12'))),
      );
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.money, casey.id));
    });

    testWidgets('in Events, a row that owes opens Owed to you in Events', (
      tester,
    ) async {
      await openExpense(
        tester,
        'pizza',
        seed: seedPizza,
        tabRoot: AppRoutes.events,
        back: ExpenseBack.event,
      );
      await tester.tap(
        inRow(personRow('Casey'), find.text(strings.expenseScreenOwes(r'$12'))),
      );
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.owedOn(AppRoutes.events, casey.id));
      expect(find.byType(AppTabBar), findsOneWidget);
    });

    testWidgets('offline, Nudge is off', (tester) async {
      await openExpense(
        tester,
        'pizza',
        seed: seedPizza,
        online: FakeOnlineStatus(online: false),
      );
      expect(
        tester
            .widget<NudgeButton>(onExpense(find.byType(NudgeButton)))
            .onPressed,
        isNull,
      );
    });

    testWidgets('you paid and nobody has paid you yet: Edit opens the form, '
        'and the line says only you can change it', (tester) async {
      await openExpense(
        tester,
        'pizza',
        seed: (money) => seedPizza(money, anyPaid: false),
      );
      expect(
        onExpense(find.text(strings.expenseScreenOnlyYou)),
        findsOneWidget,
      );
      await tester.tap(find.bySemanticsLabel(strings.expenseScreenEdit));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.editExpense('pizza'));
    });
  });

  group('states', () {
    testWidgets('a cost that isn\'t there says so and offers the way back', (
      tester,
    ) async {
      await openExpense(tester, 'nothing', seed: (_) {});
      expect(
        onExpense(find.text(strings.expenseScreenNotFoundTitle)),
        findsOneWidget,
      );
      await tester.tap(
        onExpense(
          find.text(strings.expenseScreenNotFoundBack(strings.tabMoney)),
        ).first,
      );
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.money);
    });

    testWidgets('a failed load says so, and Try again loads it', (
      tester,
    ) async {
      final money = await openExpense(
        tester,
        'groceries',
        seed: (money) {
          seedGroceries(money);
          money.failure = MoneyFailureKind.offline;
        },
      );
      expect(
        onExpense(find.text(strings.expenseScreenLoadFailedTitle)),
        findsOneWidget,
      );
      money.failure = null;
      await tester.tap(onExpense(find.byType(AppButton)).first);
      await tester.pumpAndSettle();
      expect(onExpense(find.text('Groceries')), findsOneWidget);
    });

    testWidgets('live: a share marked paid turns to Paid, and a deleted cost '
        'says it is gone', (tester) async {
      final money = await openExpense(
        tester,
        'pizza',
        seed: (money) => seedPizza(money, anyPaid: false),
      );
      await money.markPaid(
        alex.id,
        BalanceSide.owedToYou,
        MoneyScope.group(seedGroup),
      );
      money.emitChange();
      await tester.pumpAndSettle();
      expect(
        inRow(personRow('Alex'), find.text(strings.expenseScreenPaid)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(strings.expenseScreenEdit), findsNothing);

      await money.undoPaid(money.marks.single);
      await money.deleteExpense('pizza');
      money.emitChange();
      await tester.pumpAndSettle();
      expect(
        onExpense(find.text(strings.expenseScreenNotFoundTitle)),
        findsOneWidget,
      );
    });
  });
}
