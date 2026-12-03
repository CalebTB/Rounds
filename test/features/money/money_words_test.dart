import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:rounds/features/money/money_words.dart';
import 'package:rounds/l10n/generated/app_localizations.dart';

void main() {
  final strings = lookupAppLocalizations(const Locale('en'));

  test('whole dollars drop their cents, other amounts keep them', () {
    expect(strings.amount(1800), r'$18');
    expect(strings.amount(1250), r'$12.50');
    expect(strings.amount(333), r'$3.33');
    expect(strings.amount(0), r'$0');
  });

  test('amounts with cents always show them', () {
    expect(strings.amountWithCents(9600), r'$96.00');
    expect(strings.amountWithCents(1600), r'$16.00');
    expect(strings.amountWithCents(100000000), r'$1,000,000.00');
  });
}
