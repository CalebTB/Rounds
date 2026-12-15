import '../../l10n/generated/app_localizations.dart';
import '../event_pay/event_dues.dart';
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

  /// A cost on the Costs card as [personId] stands on it (money-1): "Turkey
  /// and groceries $120 · you owe Jordan $15" while they owe a share
  /// (V2CostPay), "… · Paid" once it is paid, and for the one who paid it
  /// "Groceries $96 · 2 haven't paid" (V2NudgeEvent) or "… · everyone's
  /// paid"; the cost alone when they aren't in it, or paid it for no one
  /// else. [payerName] names the payer, "Someone" when it can't be read.
  String costsRowLine(
    Expense cost, {
    required String? personId,
    required String? payerName,
  }) {
    final note = cost.note;
    final whole = amount(cost.amountCents);
    return switch (CostStanding.of(cost, personId)) {
      YouOwe(:final cents) => costsYouOweLine(
        note,
        whole,
        payerName ?? costsSomeone,
        amount(cents),
      ),
      SharePaid() => costsPaidRow(note, whole),
      YouPaid(others: 0) || NotIn() => costsCardLineNotIn(note, whole),
      YouPaid(unpaid: 0) => costsEveryonePaid(note, whole),
      YouPaid(:final unpaid) => costsUnpaidLine(note, whole, unpaid),
    };
  }

  /// The Costs card before any cost, with the host's estimate
  /// (V2CostEvent): "About $15 each · Jordan's estimate", "your estimate"
  /// for the host, and "the host's estimate" when [hostName] can't be read.
  String costsEstimate(
    int cents, {
    required bool hosting,
    required String? hostName,
  }) {
    final each = amount(cents);
    if (hosting) return costsEstimateYours(each);
    return hostName == null
        ? costsEstimateNoHost(each)
        : costsEstimateLine(each, hostName);
  }

  /// Who paid a past event's cost and each share (MvpEventPast: "Sam paid
  /// $64 · $8 each"), "You paid …" for [personId]'s own, and "Someone
  /// paid …" when [payerName] can't be read, the payer having left. While
  /// [personId] still owes their share it says so instead: "Sam paid $48 ·
  /// you owe $12" (money-1; Caleb, Dec 14, 2026).
  String costsPaidLine(
    Expense cost, {
    required String? personId,
    required String? payerName,
  }) {
    final whole = amount(cost.amountCents);
    final payer = payerName ?? costsSomeone;
    if (CostStanding.of(cost, personId) case YouOwe(:final cents)) {
      return costsPastYouOwe(payer, whole, amount(cents));
    }
    final each = amount(cost.eachCents);
    return cost.payerId == personId
        ? costsPastYouPaid(whole, each)
        : costsPastPaidBy(payer, whole, each);
  }
}
