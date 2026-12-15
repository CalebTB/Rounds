// The even split, the one place the app works shares out (money-1, Part
// C): every total from a cent to `expense_amount_max_cents` among 1 to 30
// people adds up to the cent, the payer's row carrying the leftover, as
// `add_expense` makes them on the server.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/money/even_split.dart';

/// `expense_amount_max_cents` in `app_config`: $10,000.
const maxCents = 1000000;
const mostPeople = 30;

void main() {
  test('every total among 1 to 30 people adds up to the cent', () {
    final wrong = <String>[];
    for (var count = 1; count <= mostPeople; count++) {
      for (var total = 1; total <= maxCents; total++) {
        final split = EvenSplit(totalCents: total, count: count);
        final each = split.each;
        final payer = split.payerShare;
        if (payer + each * (count - 1) != total ||
            each < 0 ||
            payer < each ||
            payer - each >= count) {
          wrong.add('$total among $count');
          if (wrong.length > 5) break;
        }
      }
    }
    expect(wrong, isEmpty);
  });

  test('the payer carries the leftover cents', () {
    final split = EvenSplit(totalCents: 12000, count: 7);
    expect(split.each, 1714);
    expect(split.leftover, 2);
    expect(split.payerShare, 1716);
    expect(
      split.sharesOf(['sam', 'jordan', 'alex', 'riley', 'casey', 'morgan',
        'taylor'], payerId: 'sam'),
      {
        'sam': 1716,
        'jordan': 1714,
        'alex': 1714,
        'riley': 1714,
        'casey': 1714,
        'morgan': 1714,
        'taylor': 1714,
      },
    );
  });

  test('the shares of a list add up to the total', () {
    for (final (total, people) in [(1, 1), (7, 3), (12000, 8), (999999, 29)]) {
      final ids = [for (var i = 0; i < people; i++) 'p$i'];
      final shares = EvenSplit(
        totalCents: total,
        count: people,
      ).sharesOf(ids, payerId: 'p0');
      expect(shares.values.reduce((a, b) => a + b), total);
    }
  });

  test('a share under a cent is not a split the server takes', () {
    expect(EvenSplit(totalCents: 7, count: 8).everyonePays, isFalse);
    expect(EvenSplit(totalCents: 8, count: 8).everyonePays, isTrue);
    expect(const EvenSplit(totalCents: 100, count: 0).each, 0);
    expect(const EvenSplit(totalCents: 100, count: 0).everyonePays, isFalse);
  });

  test('Add expense shows the same share', () {
    // `ExpenseForm.eachCents` reads `EvenSplit.each`; the share line's
    // "$16.00 each" is the share everyone but the payer owes.
    expect(EvenSplit(totalCents: 9600, count: 6).each, 1600);
    expect(EvenSplit(totalCents: 10000, count: 3).each, 3333);
  });
}
