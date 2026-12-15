// Money in the event (money-1, Builds 2, 5 and 6): the host's estimate on
// the host line and in the Costs card before any cost (V2CostEvent); the
// Costs card as you stand on a cost, "you owe Jordan $16", "Paid", the
// total over several, and for its payer "2 haven't paid" (V2NudgeEvent);
// and the pay sheet it opens (V2CostPay), its links only when set, and
// Mark as paid and Undo on this event alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/event_costs_card.dart';
import 'package:rounds/features/event_pay/pay_due_section.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/features/money/pay_links.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'event_costs_test.dart' show groceries, six;
import 'event_test_kit.dart';
import 'past_event_costs_test.dart' show bonfire, smores;

Finder get costsCard => onEvent(find.byType(EventCostsCard));

Finder inCard(Finder finder) =>
    find.descendant(of: costsCard, matching: finder);

/// [finder] on the pay sheet.
Finder inSheet(Finder finder) =>
    find.descendant(of: find.byType(PayDueSection), matching: finder);

/// Jordan's pay links as V2CostPay has them: all three.
const jordanLinks = PayLinks(
  venmo: 'jordan-k',
  cashApp: 'jordank',
  zelle: 'jordan@example.com',
);

/// [cost] with [people]'s shares marked paid by them.
void payShares(EventWorld world, Expense cost, Set<String> people) =>
    world.money.put(
      Expense(
        id: cost.id,
        eventId: cost.eventId,
        eventTitle: cost.eventTitle,
        payerId: cost.payerId,
        amountCents: cost.amountCents,
        note: cost.note,
        createdAt: cost.createdAt,
        shares: [
          for (final share in cost.shares)
            people.contains(share.personId)
                ? ExpenseShare(
                    personId: share.personId,
                    amountCents: share.amountCents,
                    paidAt: cost.createdAt,
                    markedBy: share.personId,
                  )
                : share,
        ],
      ),
    );

Future<void> tapCard(WidgetTester tester, Finder line) async {
  await tester.ensureVisible(line);
  await tester.pumpAndSettle();
  await tester.tap(line);
  await tester.pumpAndSettle();
}

void main() {
  group('the estimate', () {
    testWidgets('before answering, the host line and the Costs card carry '
        'it (V2CostEvent), with no chevron', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving(costPerHeadCents: 1500);
      await world.pump(tester);
      await openEvent(tester, id);

      expect(
        onEvent(find.text('Hosted by Jordan · about \$15 each')),
        findsOneWidget,
      );
      expect(
        inCard(find.text('About \$15 each · Jordan’s estimate')),
        findsOneWidget,
      );
      expect(inCard(find.byType(AppRowChevron)), findsNothing);
    });

    testWidgets('the host reads it as theirs, and cents show', (tester) async {
      final world = EventWorld(jordan);
      final id = world.friendsgiving(costPerHeadCents: 1250);
      await world.pump(tester);
      await openEvent(tester, id);

      expect(
        onEvent(find.text('You’re hosting · about \$12.50 each')),
        findsOneWidget,
      );
      expect(
        inCard(find.text('About \$12.50 each · your estimate')),
        findsOneWidget,
      );
    });

    testWidgets('it stays once you answer, and gives way to the first '
        'cost in the card, not on the host line', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving(costPerHeadCents: 1500);
      world.answers(id, {alex: RsvpResponse.going});
      await world.pump(tester);
      await openEvent(tester, id);
      expect(
        inCard(find.text('About \$15 each · Jordan’s estimate')),
        findsOneWidget,
      );

      groceries(world, id);
      world.money.emitChange();
      await tester.pumpAndSettle();
      expect(
        inCard(find.text('Groceries \$96 · you owe Jordan \$16')),
        findsOneWidget,
      );
      expect(
        onEvent(find.text('Hosted by Jordan · about \$15 each')),
        findsOneWidget,
      );
    });

    testWidgets('with none, the host line is as it was and no card shows', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      await world.pump(tester);
      await openEvent(tester, id);

      expect(onEvent(find.text('Hosted by Jordan')), findsOneWidget);
      expect(inCard(find.text(strings.costsCardTitle)), findsNothing);
    });
  });

  group('the Costs line', () {
    testWidgets('a share you owe reads what and to whom (V2CostPay)', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      groceries(world, id, note: 'Turkey and groceries', cents: 12000);
      await world.pump(tester);
      await openEvent(tester, id);

      expect(
        inCard(find.text('Turkey and groceries \$120 · you owe Jordan \$20')),
        findsOneWidget,
      );
    });

    testWidgets('a share marked paid reads Paid', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      payShares(world, groceries(world, id), {alex.id});
      await world.pump(tester);
      await openEvent(tester, id);

      expect(inCard(find.text('Groceries \$96 · Paid')), findsOneWidget);
    });

    testWidgets('its payer reads how many haven\'t paid (V2NudgeEvent), '
        'and everyone\'s paid at the end, and opens the cost', (tester) async {
      final world = EventWorld(jordan);
      final id = world.friendsgiving();
      groceries(world, id, people: [jordan.id, sam.id, alex.id]);
      await world.pump(tester);
      await openEvent(tester, id);
      expect(
        inCard(find.text('Groceries \$96 · 2 haven’t paid')),
        findsOneWidget,
      );

      // Sam and Alex mark theirs paid on their own phones.
      payShares(world, world.money.stored('groceries')!, {sam.id, alex.id});
      world.money.emitChange();
      await tester.pumpAndSettle();
      expect(
        inCard(find.text('Groceries \$96 · everyone’s paid')),
        findsOneWidget,
      );

      await tapCard(tester, costsCard);
      expect(
        routerPath(tester),
        AppRoutes.expenseOn(AppRoutes.events, 'groceries'),
      );
      expect(find.byType(ExpenseScreen), findsOneWidget);
    });

    testWidgets('owing on several costs, a line reads the total, and the '
        'sheet lists each', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      groceries(world, id, ago: const Duration(days: 1));
      groceries(
        world,
        id,
        id: 'wine',
        note: 'Wine',
        cents: 3000,
        people: [jordan.id, alex.id, sam.id],
      );
      world.money.putPayLinks(jordan.id, jordanLinks);
      await world.pump(tester);
      await openEvent(tester, id);

      final lines = tester
          .widgetList<OneLineText>(inCard(find.byType(OneLineText)))
          .map((line) => line.text)
          .toList();
      expect(lines, [
        'You owe \$26 in all',
        'Wine \$30 · you owe Jordan \$10',
        'Groceries \$96 · you owe Jordan \$16',
      ]);

      await tapCard(tester, inCard(find.text('You owe \$26 in all')));
      expect(find.text('You owe Jordan \$26.00'), findsOneWidget);
      expect(inSheet(find.text('Wine · \$10.00')), findsOneWidget);
      expect(inSheet(find.text('Groceries · \$16.00')), findsOneWidget);
    });
  });

  group('the pay sheet', () {
    testWidgets('opens from the line with what V2CostPay shows', (
      tester,
    ) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      groceries(world, id, note: 'Turkey and groceries', cents: 12000);
      world.money.putPayLinks(jordan.id, jordanLinks);
      await world.pump(tester);
      await openEvent(tester, id);
      await tapCard(tester, costsCard);

      expect(find.text('You owe Jordan \$20.00'), findsOneWidget);
      expect(
        find.text('Friendsgiving · Turkey and groceries'),
        findsOneWidget,
      );
      for (final words in [
        strings.eventPayVenmo,
        'Opens Venmo with \$20.00 filled in',
        strings.eventPayCashApp,
        'Opens Cash App with \$20.00 filled in',
        'Copy Jordan’s Zelle',
        strings.eventPayZelleNote,
        strings.settleMarkPaid,
      ]) {
        expect(inSheet(find.text(words)), findsWidgets, reason: words);
      }

      await tester.tap(inSheet(find.text(strings.eventPayVenmo)));
      await tester.pumpAndSettle();
      final venmo = world.links.opened.single;
      expect(venmo.host, 'venmo.com');
      expect(venmo.queryParameters['amount'], '20');
    });

    testWidgets('a link the payer hasn\'t set is left out; with none, the '
        'line says to pay their own way', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      groceries(world, id);
      world.money.putPayLinks(jordan.id, const PayLinks(venmo: 'jordan-k'));
      await world.pump(tester);
      await openEvent(tester, id);
      await tapCard(tester, costsCard);

      expect(inSheet(find.text(strings.eventPayVenmo)), findsOneWidget);
      expect(inSheet(find.text(strings.eventPayCashApp)), findsNothing);
      expect(inSheet(find.text('Copy Jordan’s Zelle')), findsNothing);

      world.money.putPayLinks(jordan.id, const PayLinks.none());
      Navigator.of(tester.element(find.byType(PayDueSection))).pop();
      await tester.pumpAndSettle();
      await tapCard(tester, costsCard);
      expect(inSheet(find.text(strings.eventPayVenmo)), findsNothing);
      expect(
        inSheet(find.textContaining('Pay Jordan your own way')),
        findsOneWidget,
      );
    });

    testWidgets('Mark as paid marks this event alone, shows Paid, and Undo '
        'puts it back', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      // Another event's share with Jordan, which this sheet never touches.
      final other = world.friendsgiving(title: 'Pizza night');
      groceries(world, id);
      groceries(world, other, id: 'pizza', note: 'Pizza');
      world.money.putPayLinks(jordan.id, jordanLinks);
      await world.pump(tester);
      await openEvent(tester, id);
      await tapCard(tester, costsCard);

      await tester.tap(
        find.widgetWithText(AppButton, strings.settleMarkPaid).first,
      );
      await tester.pumpAndSettle();
      final mark = world.money.marks.single;
      expect(mark.scope, MoneyScope.event(id));
      expect(mark.personId, jordan.id);
      expect(mark.amountCents, 1600);
      expect(world.money.stored('pizza')!.shareOf(alex.id)!.paid, isFalse);
      expect(inSheet(find.textContaining('marked paid')), findsOneWidget);

      await tester.tap(find.widgetWithText(AppButton, strings.settleUndo).first);
      await tester.pumpAndSettle();
      expect(world.money.undone.single, mark);
      expect(
        inSheet(find.widgetWithText(AppButton, strings.settleMarkPaid)),
        findsWidgets,
      );

      Navigator.of(tester.element(find.byType(PayDueSection))).pop();
      await tester.pumpAndSettle();
      expect(
        inCard(find.text('Groceries \$96 · you owe Jordan \$16')),
        findsOneWidget,
      );
    });

    testWidgets('owing two people, each has their own part', (tester) async {
      final world = EventWorld(alex);
      final id = world.friendsgiving();
      groceries(world, id);
      world.money.split(
        id: 'wine',
        eventId: id,
        eventTitle: 'Friendsgiving',
        payerId: sam.id,
        amountCents: 3000,
        note: 'Wine',
        people: [for (final person in six) person.id],
        createdAt: noonInCentral.toUtc(),
      );
      await world.pump(tester);
      await openEvent(tester, id);
      await tapCard(tester, inCard(find.text('You owe \$21 in all')));

      expect(find.text('You owe \$21.00'), findsOneWidget);
      expect(find.text('Sam · \$5.00'), findsOneWidget);
      expect(find.text('Jordan · \$16.00'), findsOneWidget);
      expect(find.byType(PayDueSection), findsNWidgets(2));
    });
  });

  testWidgets('on a past event, a cost you still owe on opens the pay '
      'sheet, its card unchanged', (tester) async {
    final (world, id) = bonfire();
    smores(world, id);
    await world.pump(tester);
    await openEvent(tester, id);

    await tapCard(tester, onEvent(find.text('S’mores + firewood')));
    expect(find.text('You owe Sam \$8.00'), findsOneWidget);
    expect(find.byType(ExpenseScreen), findsNothing);
  });
}
