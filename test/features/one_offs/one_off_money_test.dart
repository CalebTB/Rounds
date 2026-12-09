// A one-off's Money tab (Sprint 17, V2OneOffMoney): "No costs yet" with
// Add an expense; then this event's costs and balances alone, from the
// money functions with the event's scope; Add expense opens on the event
// and splits among the accounts going, never a web guest.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/features/money/expense.dart';

import '../../support/app_harness.dart';
import 'one_off_world.dart';

void main() {
  Future<OneOffWorld> inMoney(
    WidgetTester tester,
    String Function(OneOffWorld world) pick, {
    void Function(OneOffWorld world)? before,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    final world = OneOffWorld();
    world.lastGroup.oneOffs[sam.id] = pick(world);
    before?.call(world);
    await world.pump(tester, phone: phone, textScale: textScale);
    await openTab(tester, strings.tabMoney);
    expect(locationOf(tester), AppRoutes.oneOffMoney);
    return world;
  }

  void pizza(OneOffWorld world) => world.money.put(
    Expense(
      id: 'pizza',
      eventId: world.housewarming,
      eventTitle: 'Maya’s housewarming',
      payerId: jordan.id,
      amountCents: 3000,
      note: 'Pizza',
      createdAt: testToday.toUtc(),
      shares: [
        for (final id in [jordan.id, sam.id, priya.id])
          ExpenseShare(
            personId: id,
            amountCents: 1000,
            paidAt: null,
            markedBy: null,
          ),
      ],
    ),
  );

  testWidgets('with no costs it says so, for this event', (tester) async {
    final world = await inMoney(tester, (world) => world.birthday);
    expect(find.text(strings.moneyTabEmptyTitle), findsOneWidget);
    expect(
      find.text(strings.oneOffMoneyEmptyMessage(AppConfig.appName)),
      findsOneWidget,
    );
    expect(find.text(strings.moneyTabEmptyAction), findsOneWidget);
    expect(world.money.groupsAsked.toSet(), {world.birthday});
  });

  testWidgets('its costs and balances are this event\'s alone', (
    tester,
  ) async {
    final world = await inMoney(
      tester,
      (world) => world.housewarming,
      before: pizza,
    );
    expect(find.text('Pizza'), findsOneWidget);
    expect(find.text('Jordan'), findsWidgets);
    expect(world.money.groupsAsked.toSet(), {world.housewarming});
  });

  testWidgets('Add expense opens on the event and splits among the accounts '
      'going', (tester) async {
    await inMoney(tester, (world) => world.housewarming);
    await tester.tap(find.bySemanticsLabel(strings.moneyTabAddExpense));
    await tester.pumpAndSettle();
    expect(find.text(strings.expenseFormNewTitle), findsWidgets);
    expect(find.text('Maya’s housewarming'), findsOneWidget);
    expect(find.text('Priya'), findsWidgets);
    // Alex answered on the web only: not in a split until Sprint 21.
    expect(find.text('Alex'), findsNothing);
  });

  testWidgets('it holds on the smallest phone at the largest text', (
    tester,
  ) async {
    await inMoney(
      tester,
      (world) => world.housewarming,
      before: pizza,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    expect(tester.takeException(), isNull);
  });
}
