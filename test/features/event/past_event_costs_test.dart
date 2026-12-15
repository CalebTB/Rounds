// A past event keeps its costs (MvpEventPast; Sprint 10): "$56 spent" and
// "Settled · all paid back" beside how many went, or what is still owed;
// each cost's card, "S'mores + firewood · Sam paid $56 · $8 each" with the
// Settled chip once everyone has paid, opening its Expense screen; heard
// live.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/event/past_event_costs.dart';
import 'package:rounds/features/event/past_event_page.dart';
import 'package:rounds/features/event/past_event_stats.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money/money_repository.dart';

import '../../support/app_harness.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import 'event_test_kit.dart';

final seven = [sam, jordan, alex, riley, casey, morgan, taylor];

/// Bonfire night, over, Alex signed in, with Sam, Jordan, Alex and Riley
/// going.
(EventWorld, String) bonfire() {
  final world = EventWorld(alex);
  final id = world.friendsgiving(
    host: sam,
    title: 'Bonfire night',
    start: StartsAt(
      zone.momentAt(const CalendarDay(2026, 10, 17), const ClockTime(19, 0)),
    ),
    placeName: 'Sam’s backyard',
  );
  world.answers(id, {
    sam: RsvpResponse.going,
    jordan: RsvpResponse.going,
    alex: RsvpResponse.going,
    riley: RsvpResponse.going,
  });
  return (world, id);
}

/// [payer]'s $56 of s'mores and firewood, $8 each among everyone.
Expense smores(
  EventWorld world,
  String eventId, {
  String id = 'smores',
  String note = 'S’mores + firewood',
  String? payerId,
  int cents = 5600,
  Duration ago = const Duration(days: 40),
}) => world.money.split(
  id: id,
  eventId: eventId,
  eventTitle: 'Bonfire night',
  payerId: payerId ?? sam.id,
  amountCents: cents,
  note: note,
  people: [for (final person in seven) person.id],
  createdAt: noonInCentral.subtract(ago).toUtc(),
);

/// [cost] with every share paid.
Expense settled(EventWorld world, Expense cost) {
  final paid = Expense(
    id: cost.id,
    eventId: cost.eventId,
    eventTitle: cost.eventTitle,
    payerId: cost.payerId,
    amountCents: cost.amountCents,
    note: cost.note,
    createdAt: cost.createdAt,
    shares: [
      for (final share in cost.shares)
        ExpenseShare(
          personId: share.personId,
          amountCents: share.amountCents,
          paidAt: share.paidAt ?? cost.createdAt,
          markedBy: share.markedBy ?? share.personId,
        ),
    ],
  );
  world.money.put(paid);
  return paid;
}

Finder get stats => onEvent(find.byType(PastEventStats));
Finder get costs => onEvent(find.byType(PastEventCosts));
Finder inCosts(Finder finder) => find.descendant(of: costs, matching: finder);
Finder inStats(Finder finder) => find.descendant(of: stats, matching: finder);

void main() {
  testWidgets('settled: "\$56 spent", "Settled · all paid back", and the '
      'cost\'s card with who paid, each share and the Settled chip', (
    tester,
  ) async {
    final (world, id) = bonfire();
    settled(world, smores(world, id));
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.byType(PastEventPage)), findsOneWidget);
    expect(inStats(find.text('4')), findsOneWidget);
    expect(inStats(find.text('\$56')), findsOneWidget);
    expect(inStats(find.text(strings.costsPastSpent)), findsOneWidget);
    expect(inStats(find.text(strings.costsSettled)), findsOneWidget);
    expect(inStats(find.text(strings.costsPastAllPaidBack)), findsOneWidget);

    expect(inCosts(find.text('S’mores + firewood')), findsOneWidget);
    expect(inCosts(find.text('Sam paid \$56 · \$8 each')), findsOneWidget);
    final chip = tester.widget<AppChip>(inCosts(find.byType(AppChip)));
    expect(chip.label, strings.costsSettled);
    expect(chip.tone, AppChipTone.positive);
    expect(chip.showCheck, isTrue);
  });

  testWidgets('while shares are unpaid: what is still owed, and no chip', (
    tester,
  ) async {
    final (world, id) = bonfire();
    smores(world, id);
    await world.pump(tester);
    await openEvent(tester, id);

    // Six of seven $8 shares are owed; Sam's own is paid.
    expect(inStats(find.text('\$48')), findsOneWidget);
    expect(inStats(find.text(strings.costsPastStillOwed)), findsOneWidget);
    expect(inStats(find.text(strings.costsSettled)), findsNothing);
    expect(inCosts(find.byType(AppChip)), findsNothing);
  });

  testWidgets('your own cost says "You paid", and a payer who left is '
      '"Someone"', (tester) async {
    final (world, id) = bonfire();
    smores(world, id, payerId: alex.id, ago: const Duration(days: 41));
    smores(world, id, id: 'gone', note: 'Ice', payerId: 'someone-who-left');
    await world.pump(tester);
    await openEvent(tester, id);

    expect(inCosts(find.text('You paid \$56 · \$8 each')), findsOneWidget);
    // Alex still owes the one who left an $8 share (money-1).
    expect(
      inCosts(find.text('Someone paid \$56 · you owe \$8')),
      findsOneWidget,
    );
    // Both costs add up.
    expect(inStats(find.text('\$112')), findsOneWidget);
  });

  testWidgets('your own cost\'s card opens its Expense screen inside the '
      'tab (one you owe on opens the pay sheet: event_cost_lines_test.dart)', (
    tester,
  ) async {
    final (world, id) = bonfire();
    smores(world, id, payerId: alex.id);
    await world.pump(tester);
    await openEvent(tester, id);

    final card = inCosts(find.text('S’mores + firewood'));
    await tester.ensureVisible(card);
    await tester.pumpAndSettle();
    await tester.tap(card);
    await tester.pumpAndSettle();
    expect(routerPath(tester), AppRoutes.expenseOn(AppRoutes.events, 'smores'));
    expect(
      tester.widget<ExpenseScreen>(find.byType(ExpenseScreen)).expenseId,
      'smores',
    );
  });

  testWidgets('the last share paid on another phone shows Settled without a '
      'pull down', (tester) async {
    final (world, id) = bonfire();
    final cost = smores(world, id);
    await world.pump(tester);
    await openEvent(tester, id);
    expect(inStats(find.text(strings.costsSettled)), findsNothing);

    settled(world, cost);
    world.money.emitChange();
    await tester.pumpAndSettle();
    expect(inStats(find.text(strings.costsSettled)), findsOneWidget);
    expect(inCosts(find.byType(AppChip)), findsOneWidget);
  });

  testWidgets('costs that can\'t be read leave the went stat alone', (
    tester,
  ) async {
    final (world, id) = bonfire();
    smores(world, id);
    world.money.failure = MoneyFailureKind.offline;
    await world.pump(tester);
    await openEvent(tester, id);

    expect(inStats(find.byType(AppCard)), findsOneWidget);
    expect(inCosts(find.byType(AppCard)), findsNothing);
  });

  group('sizes', () {
    setUpAll(loadRoboto);

    for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('the stats and costs with long words: nothing is clipped '
            'on the ${phone.name} at ${scale}x text', (tester) async {
          final (world, id) = bonfire();
          settled(
            world,
            smores(
              world,
              id,
              note: 'Firewood, snacks and the long drive up',
              cents: 1234500,
            ),
          );
          smores(world, id, id: 'b', note: 'Ice', payerId: jordan.id);
          await world.pump(tester, phone: phone, textScale: scale);
          await openEvent(tester, id);

          for (final card in tester.widgetList<AppCard>(
            inStats(find.byType(AppCard)),
          )) {
            await expectReachable(tester, find.byWidget(card), tappable: false);
          }
          for (final card in tester.widgetList<AppCard>(
            inCosts(find.byType(AppCard)),
          )) {
            await expectReachable(tester, find.byWidget(card));
          }
          await expectReachable(
            tester,
            pageButton(strings.pastEventDoItAgain),
            whole: true,
          );
          expectNoBrokenWords(
            tester,
            within: onEvent(find.byType(PastEventPage)),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
