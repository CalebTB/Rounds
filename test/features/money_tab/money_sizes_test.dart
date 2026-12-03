// The Money tab (MvpMoney, MvpMoneyEmpty, MvpMoneySquare) and the Expense
// screen (MvpExpense, MvpExpenseMine) hold on the smallest, an everyday and
// the largest phone, at 1x, 2x and 3.1x text: every word readable and
// none broken, every button whole, nothing cut short; and with long
// content, nothing overflows (Sprint 10).
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show RichText;
import 'package:rounds/core/config/app_config.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/expense/expense_screen.dart';
import 'package:rounds/features/money_tab/activity_row.dart';
import 'package:rounds/features/money_tab/money_screen.dart';
import 'package:rounds/features/money_tab/money_totals.dart';

import '../../support/app_harness.dart';
import '../../support/fake_auth.dart';
import '../../support/real_font.dart';
import '../../support/one_line_words.dart';
import '../../support/reachable.dart';
import 'money_test_kit.dart';

Finder onExpense(Finder finder) =>
    find.descendant(of: find.byType(ExpenseScreen), matching: finder);

Future<HeldMoney> pumpSam(
  WidgetTester tester, {
  required Phone phone,
  required double scale,
  required void Function(HeldMoney money) seed,
}) async {
  final auth = FakeAuth.signedInAs(sam);
  final money = moneyFor(() => auth.current?.id);
  seed(money);
  await pumpApp(
    tester,
    auth: auth,
    money: money,
    phone: phone,
    textScale: scale,
  );
  return money;
}

/// The longest note a cost can have: 60 characters.
final longNoteText = ('Groceries, firewood, ice and the long drive up ' * 2)
    .substring(0, 60);

/// Many costs, with the longest note and event title a cost can have.
void seedLong(HeldMoney money) {
  seedMvpMoney(money);
  for (final (i, person) in [alex, riley, casey, morgan].indexed) {
    money.split(
      id: 'long-$i',
      eventId: 'long',
      eventTitle: 'The very long annual end of summer cabin weekend',
      payerId: person.id,
      amountCents: 1234567,
      note: longNoteText,
      people: [person.id, sam.id, jordan.id],
    );
  }
}

/// [finder] can be scrolled into view, inside the screen's sides, and
/// [target] in it tapped: for a row with long content, whose note and
/// events end in "…" by design, which `expectReachable` would count as cut
/// short. A balance row isn't tappable itself; its button is the target.
Future<void> expectShown(
  WidgetTester tester,
  Finder finder, {
  required Finder target,
}) async {
  expect(finder, findsOneWidget);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  expect(target.hitTestable(), findsOneWidget);
  final box = tester.getRect(finder);
  final view = tester.view;
  final screen = Offset.zero & view.physicalSize / view.devicePixelRatio;
  expect(box.left >= 0 && box.right <= screen.right, isTrue);
}

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, everydayPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('MvpMoney: nothing is clipped $where', (tester) async {
        await pumpSam(tester, phone: phone, scale: scale, seed: seedMvpMoney);
        await openMoney(tester);
        expect(tester.takeException(), isNull);

        await expectReachable(tester, topBarText(strings.tabMoney));
        await expectReachable(
          tester,
          onMoney(find.byType(MoneyTotals)),
          whole: true,
          tappable: false,
        );
        for (final name in ['Jordan', 'Alex']) {
          await expectReachable(
            tester,
            balanceRow(name),
            whole: true,
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onMoney(find.widgetWithText(AppButton, strings.moneyTabPay)),
          whole: true,
        );
        await expectReachable(
          tester,
          onMoney(find.byType(NudgeButton)),
          whole: true,
        );
        // A cost's note is one line, ending in "…" where it runs long, as
        // "Cabin + groceries" does beside its chip on a small phone (ListRow
        // README): each row shows whole and opens, and its chip is whole.
        for (final note in ['Cabin + groceries', 'Pizza', 'Groceries']) {
          final row = onMoney(find.widgetWithText(ActivityRow, note));
          await expectShown(tester, row, target: row);
          await expectReachable(
            tester,
            find.descendant(of: row, matching: find.byType(AppChip)),
            whole: true,
            tappable: false,
          );
        }
        await expectReachable(
          tester,
          onMoney(find.widgetWithText(AppChip, strings.moneyTabActivityPaid)),
          whole: true,
          tappable: false,
        );
        // A cost's note is one line, ending in "…" when it runs long.
        expectNoBrokenWordsWithEllipses(
          tester,
          within: find.byType(MoneyScreen),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpMoneyEmpty: nothing is clipped $where', (tester) async {
        await pumpSam(tester, phone: phone, scale: scale, seed: (_) {});
        await openMoney(tester);
        await expectReachable(
          tester,
          onMoney(find.text(strings.moneyTabEmptyTitle)),
        );
        await expectReachable(
          tester,
          onMoney(find.text(strings.moneyTabEmptyMessage(AppConfig.appName))),
        );
        await expectReachable(
          tester,
          onMoney(find.widgetWithText(AppButton, strings.moneyTabEmptyAction)),
          whole: true,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpMoneySquare: nothing is clipped $where', (tester) async {
        await pumpSam(
          tester,
          phone: phone,
          scale: scale,
          seed: (money) => money.put(
            paidBy(
              money.split(
                id: 'groceries',
                eventId: 'friendsgiving',
                eventTitle: 'Friendsgiving',
                payerId: jordan.id,
                amountCents: 9600,
                note: 'Groceries',
                people: [jordan.id, sam.id],
              ),
              sam.id,
            ),
          ),
        );
        await openMoney(tester);
        await expectReachable(
          tester,
          onMoney(find.text(strings.moneyTabSquareTitle)),
        );
        await expectReachable(
          tester,
          onMoney(find.text(strings.moneyTabSquareMessage)),
        );
        await expectReachable(tester, onMoney(find.text('Groceries')));
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('Money with long content holds $where', (tester) async {
        await pumpSam(tester, phone: phone, scale: scale, seed: seedLong);
        await openMoney(tester);
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          onMoney(find.byType(MoneyTotals)),
          whole: true,
          tappable: false,
        );
        for (final row in onMoney(
          find.byType(BalanceRow),
        ).evaluate().toList()) {
          final shown = find.byElementPredicate((e) => e == row);
          await expectShown(
            tester,
            shown,
            target: find.descendant(
              of: shown,
              matching: find.byWidgetPredicate(
                (w) => w is AppButton || w is NudgeButton,
              ),
            ),
          );
        }
        // A cost's note in Activity is one line, ending in "…" (ListRow
        // README): the longest note is cut short on every phone.
        final longNote = onMoney(
          find.descendant(
            of: find.byType(ActivityRow),
            matching: find.text(longNoteText),
          ),
        );
        await tester.ensureVisible(longNote.first);
        await tester.pumpAndSettle();
        for (final note in tester.renderObjectList<RenderParagraph>(
          find.descendant(
            of: longNote,
            matching: find.byType(RichText),
            matchRoot: true,
          ),
        )) {
          expect(note.maxLines, 1);
          expect(note.didExceedMaxLines, isTrue);
        }
        // A cost's note and a row's events run long by design: one line,
        // and two, ending in "…" (ListRow README, "Long titles truncate
        // with an ellipsis"), so they are left out of the broken-words
        // check; every other part is checked.
        expectNoBrokenWords(tester, within: onMoney(find.byType(MoneyTotals)));
        for (final chip in onMoney(find.byType(AppChip)).evaluate().toList()) {
          expectNoBrokenWords(
            tester,
            within: find.byElementPredicate((e) => e == chip),
          );
        }
        for (final button in onMoney(
          find.byType(AppButton),
        ).evaluate().toList()) {
          expectNoBrokenWords(
            tester,
            within: find.byElementPredicate((e) => e == button),
          );
        }
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpExpense: nothing is clipped $where', (tester) async {
        await pumpSam(
          tester,
          phone: phone,
          scale: scale,
          seed: (money) => money.put(
            paidBy(
              money.split(
                id: 'groceries',
                eventId: 'friendsgiving',
                eventTitle: 'Friendsgiving',
                payerId: jordan.id,
                amountCents: 9600,
                note: 'Groceries',
                people: [jordan.id, sam.id, alex.id, riley.id],
              ),
              sam.id,
            ),
          ),
        );
        await goTo(tester, AppRoutes.expenseOn(AppRoutes.money, 'groceries'));
        expect(tester.takeException(), isNull);
        await expectReachable(tester, onExpense(find.text('Groceries')));
        await expectReachable(tester, onExpense(find.text(r'$96.00')));
        await expectReachable(
          tester,
          onExpense(find.text(strings.expenseScreenSplit(4, r'$24.00'))),
        );
        await expectReachable(
          tester,
          onExpense(find.text(strings.expenseScreenOnlyPayer('Jordan'))),
        );
        await expectReachable(
          tester,
          onExpense(
            find.widgetWithText(AppChip, strings.expenseScreenPaidForIt),
          ),
          whole: true,
          tappable: false,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('MvpExpenseMine: nothing is clipped $where', (tester) async {
        await pumpSam(
          tester,
          phone: phone,
          scale: scale,
          seed: (money) => money.put(
            paidBy(
              money.split(
                id: 'pizza',
                eventId: 'pizza-night',
                eventTitle: 'Pizza night',
                payerId: sam.id,
                amountCents: 4800,
                note: 'Pizza',
                people: [sam.id, alex.id, riley.id, casey.id],
              ),
              alex.id,
            ),
          ),
        );
        await goTo(tester, AppRoutes.expenseOn(AppRoutes.money, 'pizza'));
        expect(tester.takeException(), isNull);
        await expectReachable(
          tester,
          onExpense(find.text(strings.expenseScreenLocked(1))),
        );
        await expectReachable(
          tester,
          onExpense(find.widgetWithText(AppListRow, 'Casey')),
          whole: true,
          tappable: false,
        );
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });

      testWidgets('an Expense with long content holds $where', (tester) async {
        await pumpSam(tester, phone: phone, scale: scale, seed: seedLong);
        await goTo(tester, AppRoutes.expenseOn(AppRoutes.money, 'long-0'));
        expect(tester.takeException(), isNull);
        await expectReachable(tester, onExpense(find.text(r'$12,345.67')));
        expectNoBrokenWords(tester);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
