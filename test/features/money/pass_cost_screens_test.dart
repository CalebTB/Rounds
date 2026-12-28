// A Rounds+ pass's cost on the phone (plus-3 Part M): Money, the cost
// opened and Settle up, for whoever bought it and for a member; marking it
// paid and Undo; the lines that go once the group's Rounds+ has ended; and
// Home and a member's page, which show it in their balances.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/navigation/expense_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/app_icon/app_icon_art.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/expense/expense_view.dart';
import 'package:rounds/features/money_tab/activity_row.dart';
import 'package:rounds/features/money_tab/money_screen.dart';
import 'package:rounds/features/pass_split/pass_cost_menu.dart';
import 'package:rounds/features/settle/balance_screen.dart';

import '../../board_shots/board_world.dart';
import '../../board_shots/sprint_08_crew_shots.dart' show goIn, tapIn;
import '../../support/app_harness.dart';
import '../../support/one_line_words.dart';
import '../../support/reachable.dart';
import '../../support/real_font.dart';
import '../../support/router_path.dart';
import 'pass_cost_kit.dart';

final costPath = AppRoutes.expenseOn(AppRoutes.money, passCostId);
final settlePath = AppRoutes.settleOn(AppRoutes.money, sam.id);

const paidOrNot = 'Everyone has Rounds+, paid or not.';
const eitherWay =
    'You have Rounds+ either way. Rounds never touches the money.';

void main() {
  Future<BoardWorld> open(
    WidgetTester tester,
    String path, {
    BoardWorld? world,
    Phone phone = everydayPhone,
    double textScale = 1,
  }) async {
    final it = world ?? passCostWorld(me: alex);
    await it.pump(tester, phone: phone, textScale: textScale);
    await goIn(tester, path);
    return it;
  }

  Finder on(Type screen, Finder finder) =>
      find.descendant(of: find.byType(screen), matching: finder);
  Finder onCost(Finder finder) => on(ExpenseScreen, finder);
  Finder onSettle(Finder finder) => on(BalanceScreen, finder);

  group('Money', () {
    testWidgets('a pass\'s row says Rounds+ and the group, with the Rounds '
        'mark, and opens the cost', (tester) async {
      await open(tester, AppRoutes.money);
      final row = on(MoneyScreen, find.widgetWithText(ActivityRow, 'Rounds+'));
      expect(row, findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text(r'The Usuals · $24.99')),
        findsOneWidget,
      );
      expect(find.byType(AppIconArt), findsOneWidget);
      // The balance it makes says what it is for.
      expect(
        find.descendant(
          of: on(MoneyScreen, find.byType(BalanceRow)),
          matching: find.text('Rounds+'),
        ),
        findsOneWidget,
      );
      expectNoStandInNote();

      await tapIn(tester, row);
      expect(routerPath(tester), costPath);
    });

    testWidgets('inside another group, it isn\'t there', (tester) async {
      final world = passCostWorld(me: alex);
      world.money.splitPass(
        id: 'elsewhere',
        groupId: 'another-group',
        buyerId: jordan.id,
        shares: evenShares,
      );
      await open(tester, AppRoutes.money, world: world);
      expect(on(MoneyScreen, find.text('Rounds+')), findsNWidgets(2));
      expect(on(MoneyScreen, find.byType(BalanceRow)), findsOneWidget);
    });
  });

  group('the cost opened', () {
    testWidgets('for its buyer: who paid Apple and when, the split, Nudge, '
        'its own menu and no pencil', (tester) async {
      await open(tester, costPath, world: passCostWorld());
      for (final words in [
        'Rounds+ for The Usuals',
        'Yearly · You paid Apple on Jan 9',
        r'$24.99',
        r'Split evenly between 7 · $3.57 each',
        paidOrNot,
      ]) {
        expect(onCost(find.text(words)), findsOneWidget, reason: words);
      }
      expect(onCost(find.byType(NudgeButton)), findsNWidgets(4));
      expect(
        tester
            .widget<PassCostMenu>(
              find.byType(PassCostMenu, skipOffstage: false),
            )
            .expenseId,
        passCostId,
      );
      expectNoStandInNote();
    });

    testWidgets('nobody having paid, there is still no pencil: a pass\'s cost '
        'is changed from its menu', (tester) async {
      await open(tester, costPath, world: passCostWorld(paid: []));
      expect(find.bySemanticsLabel(strings.expenseScreenEdit), findsNothing);
    });

    testWidgets('for a member: who paid Apple, no menu, no Nudge and no line '
        'under the list', (tester) async {
      await open(tester, costPath);
      expect(
        onCost(find.text('Yearly · Sam paid Apple on Jan 9')),
        findsOneWidget,
      );
      expect(onCost(find.text(paidOrNot)), findsNothing);
      expect(
        onCost(find.text(strings.expenseScreenOnlyPayer('Sam'))),
        findsNothing,
      );
      expect(find.byType(PassCostMenu, skipOffstage: false), findsNothing);
      expect(onCost(find.byType(NudgeButton)), findsNothing);
      expectNoStandInNote();
    });

    testWidgets('shares that differ aren\'t called even', (tester) async {
      final shares = {...evenShares, sam.id: 700, alex.id: 14};
      await open(tester, costPath, world: passCostWorld(shares: shares));
      expect(onCost(find.text('Split between 7')), findsOneWidget);
    });

    testWidgets('a link that says it came from an event\'s page names the tab '
        'instead', (tester) async {
      await open(
        tester,
        AppRoutes.expenseOn(
          AppRoutes.money,
          passCostId,
          back: ExpenseBack.event,
        ),
      );
      expect(tester.takeException(), isNull);
      expect(onCost(find.text(strings.tabMoney)), findsOneWidget);
    });

    testWidgets('once the group\'s Rounds+ has ended, nobody is told they '
        'have it', (tester) async {
      await open(tester, costPath, world: passCostWorld(hasPlus: false));
      expect(find.byType(ExpenseView), findsOneWidget);
      expect(onCost(find.text(paidOrNot)), findsNothing);
    });
  });

  group('Settle up', () {
    testWidgets('lists the pass, and says they have Rounds+ either way', (
      tester,
    ) async {
      await open(tester, settlePath);
      for (final words in [
        'Rounds+ for The Usuals',
        r'Yearly · $24.99 split 7 ways',
        eitherWay,
      ]) {
        expect(onSettle(find.text(words)), findsOneWidget, reason: words);
      }
      expectNoStandInNote();
    });

    testWidgets('once the group\'s Rounds+ has ended, today\'s line is back', (
      tester,
    ) async {
      await open(
        tester,
        settlePath,
        world: passCostWorld(me: alex, hasPlus: false),
      );
      expect(onSettle(find.text(eitherWay)), findsNothing);
      expect(
        onSettle(
          find.text(strings.settleCaptionBoth(r'$3.57', 'Sam', 'Rounds')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('marked paid it says so, and Undo puts it back', (
      tester,
    ) async {
      final world = await open(tester, settlePath);
      await tapIn(
        tester,
        onSettle(find.widgetWithText(AppButton, strings.settleMarkPaid)).first,
      );
      expect(world.money.stored(passCostId)!.shareOf(alex.id)!.paid, isTrue);
      expect(
        onSettle(find.text(strings.settlePaidLine(r'$3.57', 'Rounds+', 'Sam'))),
        findsOneWidget,
      );

      await tapIn(
        tester,
        onSettle(find.widgetWithText(AppButton, strings.settleUndo)).first,
      );
      expect(world.money.stored(passCostId)!.shareOf(alex.id)!.paid, isFalse);
      expect(onSettle(find.text('Rounds+ for The Usuals')), findsOneWidget);
    });

    testWidgets('Owed to you lists it, and a tap opens the cost', (
      tester,
    ) async {
      await open(
        tester,
        AppRoutes.owedOn(AppRoutes.money, alex.id),
        world: passCostWorld(),
      );
      await tapIn(tester, onSettle(find.text('Rounds+ for The Usuals')));
      expect(find.byType(ExpenseView), findsOneWidget);
      expect(
        onCost(find.text('Yearly · You paid Apple on Jan 9')),
        findsOneWidget,
      );
    });
  });

  testWidgets('Home\'s Balances say what it is for', (tester) async {
    // Home has Balances once the group has plans.
    final world = passCostWorld(me: alex)
      ..add('Game night', StartsOn(CalendarDay(2027, 1, 14)), host: morgan);
    await world.pump(tester);
    final row = find.widgetWithText(
      BalanceRow,
      strings.homeBalancesRowYouOwe('Sam'),
    );
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: row, matching: find.text('Rounds+')),
      findsOneWidget,
    );
  });

  group('sizes', () {
    setUpAll(loadRoboto);

    for (final phone in [smallestPhone, largestPhone]) {
      for (final scale in phoneTextScales) {
        testWidgets('nothing is clipped on the ${phone.name} at ${scale}x', (
          tester,
        ) async {
          await open(tester, AppRoutes.money, phone: phone, textScale: scale);
          final row = on(
            MoneyScreen,
            find.widgetWithText(ActivityRow, 'Rounds+'),
          );
          await expectReachable(tester, row, tappable: false);
          expectNoBrokenWordsWithEllipses(
            tester,
            within: find.byType(MoneyScreen),
          );

          await goIn(tester, costPath);
          for (final words in [
            'Rounds+ for The Usuals',
            'Yearly · Sam paid Apple on Jan 9',
            r'Split evenly between 7 · $3.57 each',
          ]) {
            await expectReachable(
              tester,
              onCost(find.text(words)),
              tappable: false,
            );
          }
          expectNoBrokenWords(tester, within: find.byType(ExpenseScreen));

          await goIn(tester, settlePath);
          for (final words in [
            'Rounds+ for The Usuals',
            r'Yearly · $24.99 split 7 ways',
            eitherWay,
          ]) {
            await expectReachable(
              tester,
              onSettle(find.text(words)),
              tappable: false,
            );
          }
          expectNoBrokenWords(tester, within: find.byType(BalanceScreen));
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
