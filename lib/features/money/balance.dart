import 'package:flutter/foundation.dart';

import 'balance_side.dart';
import 'cost_kind.dart';
import 'pass_charge.dart';

/// Where the signed-in person stands with one other person, from unpaid
/// shares only (`money_balances`). Nothing is netted (build notes, set 7):
/// both sides can be owed at once, and each is settled on its own.
@immutable
class Balance {
  const Balance({
    required this.personId,
    required this.name,
    required this.youOweCents,
    required this.owedToYouCents,
    required this.nudgedAt,
  });

  final String personId;

  /// Their first name, read even after they left the group.
  final String name;

  /// What the signed-in person owes them, in cents.
  final int youOweCents;

  /// What they owe the signed-in person, in cents.
  final int owedToYouCents;

  /// When the signed-in person last nudged them about money, in UTC; null
  /// if never. Nudge reads "Nudged today" within 24 hours of it.
  final DateTime? nudgedAt;

  bool get square => youOweCents == 0 && owedToYouCents == 0;

  /// The cents owed on [side].
  int centsOn(BalanceSide side) => switch (side) {
    BalanceSide.youOwe => youOweCents,
    BalanceSide.owedToYou => owedToYouCents,
  };

  @override
  bool operator ==(Object other) =>
      other is Balance &&
      other.personId == personId &&
      other.name == name &&
      other.youOweCents == youOweCents &&
      other.owedToYouCents == owedToYouCents &&
      other.nudgedAt == nudgedAt;

  @override
  int get hashCode =>
      Object.hash(personId, name, youOweCents, owedToYouCents, nudgedAt);
}

/// One unpaid share between the signed-in person and someone else, with
/// the cost it is on (`balance_items`): a line on Settle up and Owed to
/// you ("Cabin + groceries · Cabin weekend · $108 split 6 ways · $18").
@immutable
class BalanceItem {
  const BalanceItem({
    required this.expenseId,
    this.kind = CostKind.event,
    required this.eventId,
    required this.eventTitle,
    this.passCharge,
    required this.note,
    required this.expenseCents,
    required this.peopleCount,
    required this.shareCents,
    required this.side,
    required this.createdAt,
  });

  final String expenseId;
  final CostKind kind;

  /// The event it is on, and its title. Null for a pass's cost, which is
  /// on none.
  final String? eventId;
  final String? eventTitle;

  /// What Apple charged for, for a pass's cost whose charge was read.
  final PassCharge? passCharge;

  /// What the cost was for. A pass's holds a stand-in from the server,
  /// which is never shown (`PassCostWords`).
  final String note;

  /// The whole cost, in cents.
  final int expenseCents;

  /// How many it is split between: "split 6 ways".
  final int peopleCount;

  /// This share, in cents.
  final int shareCents;

  final BalanceSide side;

  /// When the cost was added, in UTC.
  final DateTime createdAt;

  @override
  bool operator ==(Object other) =>
      other is BalanceItem &&
      other.expenseId == expenseId &&
      other.kind == kind &&
      other.eventId == eventId &&
      other.eventTitle == eventTitle &&
      other.passCharge == passCharge &&
      other.note == note &&
      other.expenseCents == expenseCents &&
      other.peopleCount == peopleCount &&
      other.shareCents == shareCents &&
      other.side == side &&
      other.createdAt == createdAt;

  @override
  int get hashCode => Object.hash(
    expenseId,
    kind,
    eventId,
    eventTitle,
    passCharge,
    note,
    expenseCents,
    peopleCount,
    shareCents,
    side,
    createdAt,
  );
}

/// One cost the signed-in person is in, as payer or with a share
/// (`money_activity`): a row of Activity ("Pizza · Pizza night · $48 · Sam
/// owes $12").
@immutable
class ActivityItem {
  const ActivityItem({
    required this.expenseId,
    this.kind = CostKind.event,
    required this.eventId,
    required this.eventTitle,
    required this.payerId,
    required this.payerName,
    required this.amountCents,
    required this.note,
    required this.createdAt,
    required this.peopleCount,
    required this.myShareCents,
    required this.myPaidAt,
    required this.owedToMeCents,
    required this.unpaidPersonIds,
  });

  final String expenseId;
  final CostKind kind;

  /// The event it is on, and its title. Null for a pass's cost, which is
  /// on none.
  final String? eventId;
  final String? eventTitle;
  final String payerId;

  /// The payer's first name, read even after they left the group.
  final String payerName;

  /// The whole cost, in cents.
  final int amountCents;

  /// What it was for. A pass's cost holds a stand-in from the server,
  /// which is never shown (`PassCostWords`).
  final String note;

  /// When it was added, in UTC: Activity is newest first.
  final DateTime createdAt;

  /// How many it is split between.
  final int peopleCount;

  /// The signed-in person's share, in cents; null when they paid it and
  /// left themselves out.
  final int? myShareCents;

  /// When their share was marked paid, in UTC; null while it is owed or
  /// when they have none.
  final DateTime? myPaidAt;

  /// What others still owe on it, when the signed-in person paid it; 0
  /// otherwise.
  final int owedToMeCents;

  /// Everyone whose share is still unpaid, the signed-in person included
  /// when theirs is.
  final List<String> unpaidPersonIds;

  /// Whether every share is paid: "Paid".
  bool get settled => unpaidPersonIds.isEmpty;

  /// What the signed-in person still owes on it, in cents: "You owe $18".
  int get youOweCents =>
      myShareCents != null && myPaidAt == null ? myShareCents! : 0;

  @override
  bool operator ==(Object other) =>
      other is ActivityItem &&
      other.expenseId == expenseId &&
      other.kind == kind &&
      other.eventId == eventId &&
      other.eventTitle == eventTitle &&
      other.payerId == payerId &&
      other.payerName == payerName &&
      other.amountCents == amountCents &&
      other.note == note &&
      other.createdAt == createdAt &&
      other.peopleCount == peopleCount &&
      other.myShareCents == myShareCents &&
      other.myPaidAt == myPaidAt &&
      other.owedToMeCents == owedToMeCents &&
      listEquals(other.unpaidPersonIds, unpaidPersonIds);

  @override
  int get hashCode => Object.hash(
    expenseId,
    kind,
    eventId,
    eventTitle,
    payerId,
    payerName,
    amountCents,
    note,
    createdAt,
    peopleCount,
    myShareCents,
    myPaidAt,
    owedToMeCents,
    Object.hashAll(unpaidPersonIds),
  );
}

/// The Money tab, and Home's Balances: everyone the signed-in person has
/// an unpaid share with, and every cost they're in (Caleb, Dec 1, decision
/// 9).
@immutable
class MoneyOverview {
  const MoneyOverview({required this.balances, required this.activity});

  const MoneyOverview.empty() : balances = const [], activity = const [];

  /// One per person with anything unpaid either way; nobody who is square.
  final List<Balance> balances;

  /// Every cost they're in, newest first.
  final List<ActivityItem> activity;

  int get youOweCents => balances.fold(0, (sum, b) => sum + b.youOweCents);
  int get owedToYouCents =>
      balances.fold(0, (sum, b) => sum + b.owedToYouCents);

  /// No cost at all: "No costs yet" (MvpMoneyEmpty).
  bool get noCosts => activity.isEmpty;

  /// Costs, but nothing owed either way: "All square" (MvpMoneySquare).
  bool get allSquare => activity.isNotEmpty && balances.isEmpty;

  /// The balance with [personId], or null when the two are square.
  Balance? balanceWith(String personId) {
    for (final balance in balances) {
      if (balance.personId == personId) return balance;
    }
    return null;
  }

  /// The events of the costs where [side] is owed with [personId], each
  /// once, newest cost first: a balance row's second line ("Cabin
  /// weekend"). [pass] stands for a pass's cost, which is on no event
  /// ("Rounds+").
  List<String> eventTitlesWith(
    String personId,
    BalanceSide side, {
    required String pass,
  }) {
    final titles = <String>[];
    for (final item in activity) {
      final owed = switch (side) {
        BalanceSide.youOwe => item.payerId == personId && item.youOweCents > 0,
        BalanceSide.owedToYou =>
          item.owedToMeCents > 0 && item.unpaidPersonIds.contains(personId),
      };
      final title = item.eventTitle ?? pass;
      if (owed && !titles.contains(title)) titles.add(title);
    }
    return titles;
  }

  @override
  bool operator ==(Object other) =>
      other is MoneyOverview &&
      listEquals(other.balances, balances) &&
      listEquals(other.activity, activity);

  @override
  int get hashCode =>
      Object.hash(Object.hashAll(balances), Object.hashAll(activity));
}
