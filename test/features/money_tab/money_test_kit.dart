import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/balance.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money_tab/money_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_money_repository.dart';

final sam = testPeople[0];
final jordan = testPeople[1];
final alex = testPeople[2];
final riley = testPeople[3];
final casey = testPeople[4];
final morgan = testPeople[5];

/// Money whose overview read can be held, so the tab can be caught
/// loading.
class HeldMoney extends FakeMoneyRepository {
  HeldMoney({required super.me, super.now});

  Completer<void>? readHold;

  @override
  Future<MoneyOverview> overview(MoneyScope scope) async {
    await readHold?.future;
    return super.overview(scope);
  }

  @override
  Future<Expense> expense(String expenseId) async {
    await readHold?.future;
    return super.expense(expenseId);
  }
}

/// Money for whoever [me] says, on the test's day.
HeldMoney moneyFor(String? Function() me) =>
    HeldMoney(me: me, now: () => testToday);

/// [expense] with [personId]'s share marked paid.
Expense paidBy(Expense expense, String personId) => Expense(
  id: expense.id,
  eventId: expense.eventId,
  eventTitle: expense.eventTitle,
  payerId: expense.payerId,
  amountCents: expense.amountCents,
  note: expense.note,
  createdAt: expense.createdAt,
  shares: [
    for (final share in expense.shares)
      share.personId == personId
          ? ExpenseShare(
              personId: share.personId,
              amountCents: share.amountCents,
              paidAt: testToday.toUtc(),
              markedBy: share.personId,
            )
          : share,
  ],
);

/// MvpMoney for Sam: Sam owes Jordan $18 for the cabin; Alex owes Sam $12
/// for pizza; and Sam has paid their share of Jordan's groceries.
void seedMvpMoney(FakeMoneyRepository money) {
  money.split(
    id: 'cabin',
    eventId: 'cabin-weekend',
    eventTitle: 'Cabin weekend',
    payerId: jordan.id,
    amountCents: 10800,
    note: 'Cabin + groceries',
    people: [jordan.id, sam.id, alex.id, riley.id, casey.id, morgan.id],
    createdAt: testToday.subtract(const Duration(days: 1)).toUtc(),
  );
  money.split(
    id: 'pizza',
    eventId: 'pizza-night',
    eventTitle: 'Pizza night',
    payerId: sam.id,
    amountCents: 2400,
    note: 'Pizza',
    people: [sam.id, alex.id],
    createdAt: testToday.subtract(const Duration(days: 2)).toUtc(),
  );
  money.put(
    paidBy(
      money.split(
        id: 'groceries',
        eventId: 'friendsgiving',
        eventTitle: 'Friendsgiving',
        payerId: jordan.id,
        amountCents: 9600,
        note: 'Groceries',
        people: [jordan.id, sam.id, alex.id, riley.id, casey.id, morgan.id],
        createdAt: testToday.subtract(const Duration(days: 3)).toUtc(),
      ),
      sam.id,
    ),
  );
}

/// Opens the Money tab and lets it settle.
Future<void> openMoney(WidgetTester tester, {bool settle = true}) async {
  await tester.tap(tabBarLabel(strings.tabMoney));
  if (settle) {
    await tester.pumpAndSettle();
    expect(find.byType(MoneyScreen).hitTestable(), findsOneWidget);
  } else {
    await tester.pump();
  }
}

/// Goes to [location] as a link inside the app does.
Future<void> goTo(WidgetTester tester, String location) async {
  GoRouter.of(tester.element(find.byType(AppTabBar))).go(location);
  await tester.pumpAndSettle();
}

/// [finder] on the Money tab.
Finder onMoney(Finder finder) =>
    find.descendant(of: find.byType(MoneyScreen), matching: finder);

/// The balance row titled [name].
Finder balanceRow(String name) =>
    onMoney(find.widgetWithText(BalanceRow, name));
