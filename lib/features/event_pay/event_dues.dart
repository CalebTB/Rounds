import 'package:flutter/foundation.dart';

import '../money/expense.dart';

/// One cost on the event with a share the person still owes.
@immutable
class OwedShare {
  const OwedShare({required this.cost, required this.cents});

  final Expense cost;

  /// The share still owed, in whole cents.
  final int cents;
}

/// Everything the person still owes one payer on one event (money-1): the
/// pay sheet's part for them, and what one Mark as paid with the event's
/// scope marks (`mark_paid`, `MoneyScope.event`).
@immutable
class EventDue {
  const EventDue({required this.payerId, required this.shares});

  final String payerId;

  /// Newest first, as the costs are read.
  final List<OwedShare> shares;

  /// The total owed to [payerId] on the event.
  int get cents => shares.fold(0, (sum, share) => sum + share.cents);
}

/// What [personId] still owes on an event's [costs], one [EventDue] per
/// payer, in the order the payers first come in the costs (newest first).
/// A cost they paid, aren't in, or whose share is paid owes nothing.
List<EventDue> eventDues(List<Expense> costs, String? personId) {
  if (personId == null) return const [];
  final byPayer = <String, List<OwedShare>>{};
  for (final cost in costs) {
    if (cost.payerId == personId) continue;
    final share = cost.shareOf(personId);
    if (share == null || share.paid) continue;
    byPayer
        .putIfAbsent(cost.payerId, () => [])
        .add(OwedShare(cost: cost, cents: share.amountCents));
  }
  return [
    for (final MapEntry(:key, :value) in byPayer.entries)
      EventDue(payerId: key, shares: value),
  ];
}

/// Where [personId] stands on one cost, for its line on the event page.
sealed class CostStanding {
  const CostStanding();

  /// [cost] as [personId] stands on it.
  factory CostStanding.of(Expense cost, String? personId) {
    if (personId != null && cost.payerId == personId) {
      final others = cost.shares.where((s) => s.personId != personId);
      return YouPaid(
        unpaid: others.where((s) => !s.paid).length,
        others: others.length,
      );
    }
    final share = personId == null ? null : cost.shareOf(personId);
    if (share == null) return const NotIn();
    return share.paid ? const SharePaid() : YouOwe(share.amountCents);
  }
}

/// They paid it: [unpaid] of the [others]' shares are still owed.
final class YouPaid extends CostStanding {
  const YouPaid({required this.unpaid, required this.others});

  final int unpaid;
  final int others;
}

/// They owe [cents] of it to its payer.
final class YouOwe extends CostStanding {
  const YouOwe(this.cents);

  final int cents;
}

/// Their share is marked paid.
final class SharePaid extends CostStanding {
  const SharePaid();
}

/// They have no share in it.
final class NotIn extends CostStanding {
  const NotIn();
}
