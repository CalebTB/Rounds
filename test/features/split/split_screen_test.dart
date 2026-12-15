// Split the cost (money-1, Part C; Done when 3 and 4): leaving someone out
// divides among the rest, the shares adding up to the total with the
// host's row carrying the leftover; the button's words; a split adds one
// cost through Add expense's method, the host paying, exactly the people
// in, and takes the offer away.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/money/money_repository.dart';
import 'package:rounds/features/money/pay_links.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_time_zone.dart';
import '../../support/real_font.dart';
import 'split_kit.dart';

/// Sam's pay links, so no sheet asks for them before the split.
const samLinks = PayLinks(venmo: 'sam-r', cashApp: null, zelle: null);

/// Sam's Home with the Taco night offer, then Split the cost opened from it.
Future<BoardWorld> openSplit(WidgetTester tester) async {
  final world = BoardWorld(money: false);
  world.money.putPayLinks(sam.id, samLinks);
  world.splits.put(offerOf(sam, groupId: world.groupId));
  await world.pump(tester);
  await tapShownSettled(tester, buttonOf(strings.splitOfferSplit));
  return world;
}

/// The words under [name] on their tile.
Finder shareOf(String name, String share) =>
    find.descendant(of: shareTile(name), matching: find.text(share));

AppButton mainButton(WidgetTester tester) =>
    tester.widget<AppButton>(find.byType(AppButton).last);

void main() {
  setUpAll(loadRoboto);

  testWidgets('everyone has an even share, the host\'s paid', (tester) async {
    await openSplit(tester);
    await typeSplitTotal(tester, '120');

    expect(shareOf(strings.splitYou, strings.splitPaid(r'$15.00')), findsOne);
    for (final name in [
      'Jordan',
      'Alex',
      'Riley',
      'Casey',
      'Morgan',
      'Robin',
    ]) {
      expect(shareOf(name, r'$15.00'), findsOneWidget, reason: name);
    }
  });

  testWidgets('leaving someone out divides among the rest, the host '
      'carrying the leftover, and tapping again brings them back', (
    tester,
  ) async {
    await openSplit(tester);
    await typeSplitTotal(tester, '120');

    await tapShownSettled(tester, shareTile('Robin'));

    // $120 among 7: $17.14 each, and the 2 cents over on Sam's row.
    expect(shareOf('Robin', strings.splitLeftOut), findsOneWidget);
    expect(shareOf(strings.splitYou, strings.splitPaid(r'$17.16')), findsOne);
    for (final name in ['Jordan', 'Alex', 'Riley', 'Casey', 'Morgan']) {
      expect(shareOf(name, r'$17.14'), findsOneWidget, reason: name);
    }
    expect(1716 + 6 * 1714, 12000);
    expect(
      find.text(strings.splitWhoCameAmong(8, 7).toUpperCase()),
      findsOneWidget,
    );
    expect(find.text(strings.splitButton(r'$120', 7)), findsWidgets);

    await tapShownSettled(tester, shareTile('Robin'));
    expect(shareOf('Robin', r'$15.00'), findsOneWidget);
    expect(find.text(strings.splitWhoCame(8).toUpperCase()), findsOneWidget);
    expect(find.text(strings.splitButton(r'$120', 8)), findsWidgets);
  });

  testWidgets('the host stays in', (tester) async {
    await openSplit(tester);
    await typeSplitTotal(tester, '120');

    await tester.tap(shareTile(strings.splitYou));
    await tester.pumpAndSettle();

    expect(shareOf(strings.splitYou, strings.splitPaid(r'$15.00')), findsOne);
    expect(find.text(strings.splitWhoCame(8).toUpperCase()), findsOneWidget);
  });

  testWidgets('the button is grey until there is a total, what it was for '
      'and someone besides the host', (tester) async {
    await openSplit(tester);

    expect(find.text(strings.splitButtonNoAmount(8)), findsWidgets);
    expect(mainButton(tester).onPressed, isNull);

    await typeSplitTotal(tester, '120');
    expect(find.text(strings.splitButton(r'$120', 8)), findsWidgets);
    expect(mainButton(tester).onPressed, isNull);

    await typeSplitNote(tester, 'Turkey and groceries');
    await tester.pumpAndSettle();
    expect(mainButton(tester).onPressed, isNotNull);

    for (final name in ['Jordan', 'Alex', 'Riley', 'Casey', 'Morgan']) {
      await tapShownSettled(tester, shareTile(name));
    }
    await tapShownSettled(tester, shareTile('Taylor'));
    expect(find.text(strings.splitButton(r'$120', 2)), findsWidgets);
    expect(mainButton(tester).onPressed, isNotNull);

    await tapShownSettled(tester, shareTile('Robin'));
    expect(find.text(strings.splitButton(r'$120', 1)), findsWidgets);
    expect(mainButton(tester).onPressed, isNull);
  });

  testWidgets('a split adds one cost, Sam paying, exactly the people in, '
      'the shares adding up; the screen closes and the offer is gone', (
    tester,
  ) async {
    final world = await openSplit(tester);
    await typeSplitNote(tester, 'Turkey and groceries');
    await typeSplitTotal(tester, '120');
    await tapShownSettled(tester, shareTile('Robin'));
    final reads = world.splits.reads;
    // The cost closes the offer on the server.
    world.splits.costAdded('taco-night');

    await tapShownSettled(tester, buttonOf(strings.splitButton(r'$120', 7)));

    final added = await world.money.eventCosts('taco-night');
    expect(added, hasLength(1));
    final expense = added.single;
    expect(expense.payerId, sam.id);
    expect(expense.amountCents, 12000);
    expect(expense.note, 'Turkey and groceries');
    expect({
      for (final share in expense.shares) share.personId,
    }, {for (final person in cameWith(sam)) person.id}..remove(robin.id));
    expect(
      expense.shares.fold<int>(0, (sum, share) => sum + share.amountCents),
      12000,
    );
    expect(expense.shareOf(sam.id)!.amountCents, 1716);

    expect(splitScreen, findsNothing);
    expect(offerCards, findsNothing);
    expect(world.splits.reads, greaterThan(reads));
    expect(world.splits.closed, isEmpty);
  });

  testWidgets('a split that doesn\'t get through says so and keeps '
      'everything', (tester) async {
    final world = await openSplit(tester);
    await typeSplitNote(tester, 'Turkey and groceries');
    await typeSplitTotal(tester, '120');
    world.money.failure = MoneyFailureKind.offline;

    await tester.ensureVisible(buttonOf(strings.splitButton(r'$120', 8)));
    await tester.pumpAndSettle();
    await tester.tap(buttonOf(strings.splitButton(r'$120', 8)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(strings.splitFailed), findsOneWidget);
    expect(splitScreen, findsOneWidget);
    expect(find.text('Turkey and groceries'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('opened with an event alone, who came is read from the '
      'offers, and a total and a note fill it in', (tester) async {
    final world = BoardWorld(money: false);
    world.splits.put(offerOf(sam, groupId: world.groupId));
    await world.pump(tester);

    unawaited(
      GoRouter.of(
        tester.element(find.byType(AppTabBar)),
      ).push(AppRoutes.split('taco-night', amountCents: 12000, note: 'Tacos')),
    );
    await tester.pumpAndSettle();

    expect(splitScreen, findsOneWidget);
    expect(find.text(r'$120.00'), findsOneWidget);
    expect(find.text('Tacos'), findsOneWidget);
    expect(shareOf('Robin', r'$15.00'), findsOneWidget);
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('the card and the split hold on a ${phone.name} at the '
        'largest text', (tester) async {
      final world = BoardWorld(money: false);
      world.money.putPayLinks(sam.id, samLinks);
      world.splits.put(offerOf(sam, groupId: world.groupId));
      await pumpApp(
        tester,
        auth: world.auth,
        crew: world.crew,
        events: world.events,
        money: world.money,
        clock: world.clock,
        timeZone: FakeTimeZone.central,
        splits: world.splits,
        phone: phone,
        textScale: largestTextScale,
      );
      expect(offerCards, findsOneWidget);

      await tapShownSettled(tester, buttonOf(strings.splitOfferSplit));
      await typeSplitNote(tester, 'Turkey and groceries');
      await typeSplitTotal(tester, '120');
      await tapShownSettled(tester, shareTile('Robin'));

      expect(shareOf('Robin', strings.splitLeftOut), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
