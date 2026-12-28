// The thank-you's offer, the pass page's row and the opened cost's menu
// (V2PlusThanksSplit, V2PlusThanksDone, V2PlusPassSplit, V2PlusPassShares;
// Motion 70; plus-3, Part B), on a page of their own until the pages they
// belong to are built.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/pass_split/pass_split_card.dart';
import 'package:rounds/features/pass_split/pass_split_done_card.dart';
import 'package:rounds/features/pass_split/pass_split_failure.dart';

import '../../board_shots/board_world.dart';
import '../../support/app_harness.dart';
import '../../support/fake_group_limits_repository.dart';
import 'pass_split_kit.dart';

/// The page the spots are on.
Finder get spotsPage => find.byType(SpotsPage);

Finder onPage(Finder matching) =>
    find.descendant(of: spotsPage, matching: matching, skipOffstage: false);

/// Sam, who just paid for The Usuals' Rounds+, on the page with the spots;
/// with [shares] it is split already.
Future<BoardWorld> openPaid(
  WidgetTester tester, {
  Map<String, int>? shares,
  Phone phone = everydayPhone,
  double textScale = 1,
}) async {
  final world = BoardWorld();
  world.groupLimits.limits = fakePlusGroupLimits;
  world.passSplits.charge(world.groupId, buyerId: sam.id);
  final cost = shares == null
      ? null
      : world.passSplits.splitElsewhere(world.groupId, shares);
  await world.pump(tester, phone: phone, textScale: textScale);
  await openSpots(tester, groupId: world.groupId, expenseId: cost);
  return world;
}

final fourWays = {sam.id: 627, jordan.id: 624, alex.id: 624, riley.id: 624};

Finder get menu => find.bySemanticsLabel(strings.passSplitMenu).first;

void main() {
  testWidgets('the offer says what each would pay, and the row is under it', (
    tester,
  ) async {
    await openPaid(tester);
    expect(onPage(find.text(strings.passSplitOfferTitle)), findsOneWidget);
    expect(
      onPage(find.text(strings.passSplitOfferLine(r'$24.99', 7, r'$3.57'))),
      findsOneWidget,
    );
    expect(
      onPage(find.text(strings.passSplitRowOffer(r'$24.99', 'The Usuals'))),
      findsOneWidget,
    );
  });

  testWidgets('split, the page under changes only once the screen is down', (
    tester,
  ) async {
    await openPaid(tester);
    await tapInView(tester, onPage(passButton(strings.passSplitIt)));
    await tester.tap(sendButton);
    await tester.pump();
    await tester.pump();
    var held = 0;
    while (passSplitScreen.evaluate().isNotEmpty) {
      held++;
      expect(onPage(find.byType(PassSplitDoneCard)), findsNothing);
      expect(onPage(find.text(strings.passSplitTitle)), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(held, greaterThan(3));

    await tester.pumpAndSettle();
    expect(onPage(find.byType(PassSplitDoneCard)), findsOneWidget);
    expect(onPage(find.byType(PassSplitCard)), findsNothing);
    expect(
      onPage(find.text(strings.passSplitDoneEach(r'$3.57'))),
      findsOneWidget,
    );
    expect(onPage(find.text(strings.passSplitRowPaid(0, 6))), findsOneWidget);
  });

  testWidgets('Not this time on the thank-you folds the offer and asks the '
      'server nothing; the row stays', (tester) async {
    final world = await openPaid(tester);
    await tapInView(tester, onPage(passButton(strings.passSplitNotThisTime)));
    expect(onPage(find.byType(PassSplitCard)), findsNothing);
    expect(onPage(find.text(strings.passSplitTitle)), findsOneWidget);
    expect(world.passSplits.closed, isEmpty);
  });

  testWidgets('a refunded charge takes both away', (tester) async {
    final world = await openPaid(tester);
    world.passSplits.refund(world.groupId);
    world.groupLimits.passChanged();
    await tester.pumpAndSettle();
    expect(onPage(find.byType(PassSplitCard)), findsNothing);
    expect(onPage(find.text(strings.passSplitTitle)), findsNothing);
  });

  testWidgets('the row counts who paid back, live, and what is left', (
    tester,
  ) async {
    final world = await openPaid(tester, shares: fourWays);
    expect(onPage(find.text(strings.passSplitAmong(4))), findsWidgets);
    expect(onPage(find.text(strings.passSplitRowPaid(0, 3))), findsOneWidget);
    expect(onPage(find.text(strings.passSplitRowLeft(r'$18.72'))), findsOne);

    world.passSplits.paid(world.groupId, jordan.id);
    world.groupLimits.passChanged();
    await tester.pumpAndSettle();
    expect(onPage(find.text(strings.passSplitRowPaid(1, 3))), findsOneWidget);
    expect(onPage(find.text(strings.passSplitRowLeft(r'$12.48'))), findsOne);

    world.passSplits
      ..paid(world.groupId, alex.id)
      ..paid(world.groupId, riley.id);
    world.groupLimits.passChanged();
    await tester.pumpAndSettle();
    expect(onPage(find.text(strings.passSplitRowPaid(3, 3))), findsOneWidget);
    expect(find.textContaining(' left'), findsNothing);
  });

  testWidgets('split, the row opens the cost in the Money tab', (tester) async {
    await openPaid(tester, shares: fourWays);
    await tapInView(tester, onPage(find.text(strings.passSplitAmong(4))).last);
    expect(find.byType(ExpenseScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('the menu', () {
    testWidgets('Undo takes the split back and closes the cost', (
      tester,
    ) async {
      final world = await openPaid(tester, shares: fourWays);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.passSplitUndo).last);
      await tester.pumpAndSettle();
      expect(world.passSplits.undone, hasLength(1));
      expect(spotsPage, findsNothing);
    });

    testWidgets('an Undo that fails says so and keeps the page', (
      tester,
    ) async {
      final world = await openPaid(tester, shares: fourWays);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      world.passSplits.failure = PassSplitFailureKind.offline;
      await tester.tap(find.text(strings.passSplitUndo).last);
      await tester.pumpAndSettle();
      expect(find.text(strings.passSplitUndoFailed), findsOneWidget);
      expect(spotsPage, findsOneWidget);

      world.passSplits.failure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(world.passSplits.undone, hasLength(1));
      expect(spotsPage, findsNothing);
    });

    testWidgets('Change starts from the shares and closes the old cost', (
      tester,
    ) async {
      final world = await openPaid(tester, shares: fourWays);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.passSplitChange).last);
      await tester.pumpAndSettle();
      expect(tileShare(tester, 'You'), strings.passSplitPaid(r'$6.27'));
      expect(tileShare(tester, 'Casey'), strings.passSplitNotIn);

      await tapInView(tester, passTile('Casey'));
      await tapInView(tester, sendButton);
      expect(world.passSplits.undone, hasLength(1));
      expect(world.passSplits.sent.single, hasLength(5));
      expect(passSplitScreen, findsNothing);
      expect(spotsPage, findsNothing);
    });

    testWidgets('once someone else has paid there is none', (tester) async {
      final world = await openPaid(tester, shares: fourWays);
      expect(menu, findsOneWidget);
      world.passSplits.paid(world.groupId, jordan.id);
      world.groupLimits.passChanged();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(strings.passSplitMenu), findsNothing);
    });
  });

  for (final phone in [smallestPhone, largestPhone]) {
    testWidgets('hold on a ${phone.name} at the largest text', (tester) async {
      final world = await openPaid(
        tester,
        phone: phone,
        textScale: largestTextScale,
      );
      expect(tester.takeException(), isNull);
      world.passSplits.splitElsewhere(world.groupId, fourWays);
      world.groupLimits.passChanged();
      await tester.pumpAndSettle();
      expect(onPage(find.byType(PassSplitDoneCard)), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
