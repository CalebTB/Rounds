// Sprint 10 · Money: the Money tab, owing, owed, square and empty;
// Settle up, Zelle's copy and paid; Owed to you and nudged; an expense,
// Jordan's and Sam's own; Add expense empty, filled, picking its event and
// asking for pay links; and Pay links in setup.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';

import '../features/expense_form/expense_form_kit.dart'
    show eventRow, mainButton, openAdd, pickEvent, typeAmount, typeNote;
import '../features/member/member_money_kit.dart' show jordanLinks;
import '../features/pay_links/pay_links_kit.dart' show PayLinksWorld;
import '../features/settle/settle_test_kit.dart' show PhoneChannel;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart';
import 'sprint_08_crew_shots.dart';

/// Taps the Money tab and lets it settle.
Future<void> openMoneyTab(WidgetTester tester) async {
  await tester.tap(tabBarLabel(strings.tabMoney));
  await tester.pumpAndSettle();
}

/// The board world, Jordan's pay links in, pumped and at [path] in Money.
Future<BoardWorld> _at(
  WidgetTester tester,
  String path, {
  BoardWorld? world,
}) async {
  final it = world ?? BoardWorld();
  it.money.putPayLinks(jordan.id, jordanLinks);
  await it.pump(tester);
  await goIn(tester, path);
  return it;
}

/// The one button labelled [label] (a button lays out both its faces).
Finder _button(String label) => find.widgetWithText(AppButton, label).first;

/// Taps [label]'s button and waits for its toast to come in.
Future<void> _tapForToast(WidgetTester tester, String label) async {
  // Not settled after the tap: the toast's stay would run out.
  await tester.ensureVisible(_button(label));
  await tester.pumpAndSettle();
  await tester.tap(_button(label));
  await tester.pump();
  await tester.pump(AppDurations.durationBase);
  await tester.pump(AppDurations.durationBase);
}

/// Add expense filled in: $96 of groceries at Friendsgiving.
Future<void> _filled(WidgetTester tester) async {
  await BoardWorld(money: false).pump(tester);
  await goIn(tester, AppRoutes.money);
  await openAdd(tester);
  await typeAmount(tester, '96');
  await typeNote(tester, 'Groceries');
  await pickEvent(tester, 'Friendsgiving');
  await still(tester);
}

final sprint10MoneyShots = [
  BoardShot(
    board: 'MvpMoney',
    dark: 'DarkMoney',
    open: (tester) => _at(tester, AppRoutes.money),
  ),
  BoardShot(
    board: 'MvpMoneySquare',
    dark: 'DarkMoneySquare',
    open: (tester) =>
        _at(tester, AppRoutes.money, world: BoardWorld(squareMoney: true)),
  ),
  BoardShot(
    board: 'MvpMoneyEmpty',
    dark: 'DarkMoneyEmpty',
    open: (tester) =>
        _at(tester, AppRoutes.money, world: BoardWorld(money: false)),
  ),
  BoardShot(
    board: 'MvpSettle',
    dark: 'DarkSettle',
    open: (tester) =>
        _at(tester, AppRoutes.settleOn(AppRoutes.money, jordan.id)),
  ),
  BoardShot(
    board: 'MvpSettleZelle',
    dark: 'DarkSettleZelle',
    open: (tester) async {
      // The phone's clipboard, which the copy waits on.
      PhoneChannel(tester);
      await _at(tester, AppRoutes.settleOn(AppRoutes.money, jordan.id));
      await _tapForToast(tester, strings.settlePayCopy);
    },
  ),
  BoardShot(
    board: 'MvpSettlePaid',
    dark: 'DarkSettlePaid',
    open: (tester) async {
      await _at(tester, AppRoutes.settleOn(AppRoutes.money, jordan.id));
      await tapIn(tester, _button(strings.settleMarkPaid));
    },
  ),
  BoardShot(
    board: 'MvpOwed',
    dark: 'DarkOwed',
    open: (tester) => _at(tester, AppRoutes.owedOn(AppRoutes.money, alex.id)),
  ),
  BoardShot(
    board: 'MvpOwedNudged',
    dark: 'DarkOwedNudged',
    open: (tester) async {
      await _at(tester, AppRoutes.owedOn(AppRoutes.money, alex.id));
      await _tapForToast(tester, strings.owedNudge('Alex'));
    },
  ),
  BoardShot(
    board: 'MvpExpense',
    dark: 'DarkExpense',
    open: (tester) =>
        _at(tester, AppRoutes.expenseOn(AppRoutes.money, 'groceries')),
  ),
  BoardShot(
    board: 'MvpExpenseMine',
    dark: 'DarkExpenseMine',
    open: (tester) =>
        _at(tester, AppRoutes.expenseOn(AppRoutes.money, 'pizza')),
  ),
  BoardShot(
    board: 'MvpExpenseNewEmpty',
    dark: 'DarkExpenseNewEmpty',
    open: (tester) async {
      await BoardWorld(money: false).pump(tester);
      await goIn(tester, AppRoutes.money);
      await openAdd(tester);
      await still(tester);
    },
  ),
  BoardShot(board: 'MvpExpenseNew', dark: 'DarkExpenseNew', open: _filled),
  BoardShot(
    board: 'MvpExpenseEvent',
    dark: 'DarkExpenseEvent',
    open: (tester) async {
      await _filled(tester);
      await tapIn(tester, eventRow);
    },
  ),
  BoardShot(
    board: 'MvpExpensePayLinks',
    dark: 'DarkExpensePayLinks',
    open: (tester) async {
      await _filled(tester);
      await tapIn(tester, mainButton);
      await still(tester);
    },
  ),
  BoardShot(
    board: 'MvpPay',
    dark: 'DarkPay',
    open: (tester) async {
      await PayLinksWorld().open(tester);
      await still(tester);
    },
  ),
];
