// How a Rounds+ pass's cost is worded (plus-3 Part M): with and without its
// plan and day, the day in this phone's zone, even and uneven shares, the
// Paid line, and Venmo's note, never the server's stand-in.
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/money/balance.dart';
import 'package:rounds/features/money/balance_side.dart';
import 'package:rounds/features/money/cost_kind.dart';
import 'package:rounds/features/money/expense.dart';
import 'package:rounds/features/money/money_scope.dart';
import 'package:rounds/features/money/paid_mark.dart';
import 'package:rounds/features/money/pass_charge.dart';
import 'package:rounds/features/money/pass_cost_words.dart';
import 'package:rounds/features/plus/pass/group_pass.dart';
import 'package:rounds/features/settle/settle_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_money_repository.dart';
import '../../support/fake_time_zone.dart';
import 'pass_cost_kit.dart';

BalanceItem item(String id, {String? title, String? note}) => BalanceItem(
  expenseId: id,
  kind: title == null ? CostKind.pass : CostKind.event,
  eventId: title,
  eventTitle: title,
  passCharge: title == null ? passCharge : null,
  note: note ?? FakeMoneyRepository.passNote,
  expenseCents: 2499,
  peopleCount: 7,
  shareCents: 357,
  side: BalanceSide.youOwe,
  createdAt: DateTime.utc(2027),
);

PaidMark mark(List<String> titles, {int passes = 1}) => PaidMark(
  scope: const MoneyScope.group('usuals'),
  personId: 'sam',
  side: BalanceSide.youOwe,
  paidAt: DateTime.utc(2027),
  amountCents: 357,
  shareCount: 1,
  eventTitles: titles,
  passCount: passes,
);

Expense cost(List<int> cents) => Expense(
  id: 'pass',
  kind: CostKind.pass,
  eventId: null,
  eventTitle: null,
  payerId: '0',
  amountCents: cents.fold(0, (sum, c) => sum + c),
  note: FakeMoneyRepository.passNote,
  createdAt: DateTime.utc(2027),
  shares: [
    for (final (i, c) in cents.indexed)
      ExpenseShare(
        personId: '$i',
        amountCents: c,
        paidAt: null,
        markedBy: null,
      ),
  ],
);

void main() {
  setUpAll(initializeDateFormatting);

  String paid(PassCharge? charge, {String? payer, int year = 2027}) =>
      strings.passCostPaidApple(
        charge,
        payer: payer,
        zone: FakeTimeZone.central,
        today: CalendarDay(year, 1, 11),
      );

  test('who paid Apple, and when', () {
    expect(paid(passCharge), 'Yearly · You paid Apple on Jan 9');
    expect(paid(passCharge, payer: 'Sam'), 'Yearly · Sam paid Apple on Jan 9');
    expect(
      paid(passCharge, year: 2028),
      'Yearly · You paid Apple on Jan 9, 2027',
    );
    // 11:30 PM on Dec 31 in Central, already January in UTC.
    final monthly = PassCharge(
      plan: PassPlan.monthly,
      chargedAt: DateTime.utc(2027, 1, 1, 5, 30),
    );
    expect(
      paid(monthly, payer: 'Sam'),
      'Monthly · Sam paid Apple on Dec 31, 2026',
    );
  });

  test('with no charge known, only who paid', () {
    expect(paid(null), 'You paid Apple');
    expect(paid(null, payer: 'Sam'), 'Sam paid Apple');
    expect(strings.passCostShareLine(null, 2499, 7), r'$24.99 split 7 ways');
    expect(strings.passCostShareLine(null, 2499, 1), r'$24.99');
  });

  test('a share\'s two lines, and with no group named', () {
    final pass = item('pass');
    expect(strings.itemTitle(pass, 'The Usuals'), 'Rounds+ for The Usuals');
    expect(strings.itemTitle(pass, null), 'Rounds+');
    expect(strings.itemLine(pass), r'Yearly · $24.99 split 7 ways');
  });

  test('evenly, but for the cents that don\'t divide', () {
    expect(cost([357, 357, 357]).splitEvenly, isTrue);
    expect(cost([834, 833, 833]).splitEvenly, isTrue);
    expect(cost([1000, 750, 750]).splitEvenly, isFalse);
    expect(cost([360, 357, 357]).splitEvenly, isFalse);
    expect(
      strings.passCostSplitLine(7, 357, evenly: true),
      r'Split evenly between 7 · $3.57 each',
    );
    expect(strings.passCostSplitLine(7, 357, evenly: false), 'Split between 7');
  });

  test('the Paid line names it, and counts it as one more', () {
    expect(strings.paidEvents(mark([])), 'Rounds+');
    expect(strings.paidEvents(mark([], passes: 2)), 'Rounds+');
    expect(strings.paidEvents(mark(['Pizza'])), 'Pizza and Rounds+');
    expect(strings.paidEvents(mark(['Pizza', 'Cabin'])), '3 costs');
    expect(
      strings.paidEvents(mark(['Pizza', 'Cabin', 'Lake'], passes: 0)),
      '3 events',
    );
  });

  test('Venmo\'s note says Rounds+ once, never the stand-in', () {
    expect(
      strings.payNote([
        item('pass'),
        item('older'),
        item('cabin', title: 'Cabin weekend', note: 'Groceries'),
      ]),
      'Rounds+, Groceries',
    );
  });

  test('the bell\'s sentence, among many and with one', () {
    expect(
      strings.passCostInboxLine('Sam', 7, 357),
      r'Sam split Rounds+ among 7 of you. Your share is $3.57.',
    );
    expect(
      strings.passCostInboxLine('Sam', 1, 2499),
      r'Sam split Rounds+ with you. Your share is $24.99.',
    );
  });
}
