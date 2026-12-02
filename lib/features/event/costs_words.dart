import '../../l10n/generated/app_localizations.dart';
import '../money/expense.dart';
import '../money/money_words.dart';

/// How the event page words its costs (MvpEvent, MvpEventPast), every
/// amount through `MoneyWords`.
extension CostsWords on AppLocalizations {
  /// A cost on the Costs card, as [personId] sees it: "Groceries $96 ·
  /// your share $16" (MvpEvent), or "Groceries $96" when they aren't in.
  String costsLine(Expense cost, {required String? personId}) {
    final share = personId == null ? null : cost.shareOf(personId);
    final whole = amount(cost.amountCents);
    return share == null
        ? costsCardLineNotIn(cost.note, whole)
        : costsCardLine(cost.note, whole, amount(share.amountCents));
  }

  /// Who paid a past event's cost and each share (MvpEventPast: "Sam paid
  /// $64 · $8 each"), "You paid …" for [personId]'s own, and "Someone
  /// paid …" when [payerName] can't be read, the payer having left.
  String costsPaidLine(
    Expense cost, {
    required String? personId,
    required String? payerName,
  }) {
    final whole = amount(cost.amountCents);
    final each = amount(cost.eachCents);
    return cost.payerId == personId
        ? costsPastYouPaid(whole, each)
        : costsPastPaidBy(payerName ?? costsSomeone, whole, each);
  }
}
