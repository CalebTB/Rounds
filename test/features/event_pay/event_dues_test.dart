// What the signed-in person owes on one event (money-1): one part per
// payer, in the order the costs come; and where they stand on each cost.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/event_pay/event_dues.dart';
import 'package:rounds/features/money/expense.dart';

ExpenseShare share(String person, int cents, {bool paid = false}) =>
    ExpenseShare(
      personId: person,
      amountCents: cents,
      paidAt: paid ? DateTime.utc(2026, 11, 28) : null,
      markedBy: paid ? person : null,
    );

Expense cost(String id, String payer, List<ExpenseShare> shares) => Expense(
  id: id,
  eventId: 'friendsgiving',
  eventTitle: 'Friendsgiving',
  payerId: payer,
  amountCents: shares.fold(0, (sum, s) => sum + s.amountCents),
  note: id,
  createdAt: DateTime.utc(2026, 11, 28),
  shares: shares,
);

void main() {
  final wine = cost('Wine', 'jordan', [
    share('jordan', 1000, paid: true),
    share('alex', 1000),
  ]);
  final pizza = cost('Pizza', 'sam', [
    share('sam', 500, paid: true),
    share('alex', 500),
  ]);
  final turkey = cost('Turkey', 'jordan', [
    share('jordan', 1600, paid: true),
    share('alex', 1600),
    share('riley', 1600, paid: true),
  ]);

  test('groups what is owed by payer, in the costs\' order', () {
    final dues = eventDues([wine, pizza, turkey], 'alex');
    expect([for (final due in dues) due.payerId], ['jordan', 'sam']);
    expect(dues.first.cents, 2600);
    expect([for (final s in dues.first.shares) s.cost.id], ['Wine', 'Turkey']);
    expect(dues.last.cents, 500);
  });

  test('a paid share, your own cost and signed out owe nothing', () {
    expect(eventDues([wine], 'jordan'), isEmpty);
    expect(eventDues([turkey], 'riley'), isEmpty);
    expect(eventDues([turkey], 'casey'), isEmpty);
    expect(eventDues([turkey], null), isEmpty);
  });

  test('where each stands on a cost', () {
    expect(CostStanding.of(turkey, 'alex'), isA<YouOwe>());
    expect((CostStanding.of(turkey, 'alex') as YouOwe).cents, 1600);
    expect(CostStanding.of(turkey, 'riley'), isA<SharePaid>());
    expect(CostStanding.of(turkey, 'casey'), isA<NotIn>());
    final payer = CostStanding.of(turkey, 'jordan') as YouPaid;
    expect((payer.unpaid, payer.others), (1, 2));
  });
}
