import '../../l10n/generated/app_localizations.dart';

/// Amounts in words, from whole cents. Every amount on screen goes through
/// these, so "$18", "$12.50" and "$96.00" are written one way.
extension MoneyWords on AppLocalizations {
  /// [cents] as the lists and totals show it: whole dollars with no cents
  /// ("$18"), and the cents only when there are some ("$12.50").
  String amount(int cents) => cents % 100 == 0
      ? moneyAmountWhole(cents / 100)
      : moneyAmountCents(cents / 100);

  /// [cents] always with its cents: "$96.00", as an expense's total, its
  /// shares and Add expense's amount show it.
  String amountWithCents(int cents) => moneyAmountCents(cents / 100);
}
