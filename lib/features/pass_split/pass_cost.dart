import 'package:flutter/foundation.dart';

import '../money/even_split.dart';
import '../plus/pass/group_pass.dart';

/// Where the split of one charge stands, as the server's `pass_cost` says.
enum PassCostState {
  /// It can be split.
  open,

  /// It is split.
  split,

  /// It can't be: refunded, its period over, or not the period the group
  /// has.
  closed,
}

/// One person's part of a split pass.
@immutable
class PassShare {
  const PassShare({
    required this.personId,
    required this.amountCents,
    required this.paid,
  });

  final String personId;
  final int amountCents;
  final bool paid;

  @override
  bool operator ==(Object other) =>
      other is PassShare &&
      other.personId == personId &&
      other.amountCents == amountCents &&
      other.paid == paid;

  @override
  int get hashCode => Object.hash(personId, amountCents, paid);
}

/// What the signed-in person last paid Apple for a group's Rounds+, and
/// where its split stands (plus-3). Only the buyer has one: the server
/// answers everyone else with nothing.
@immutable
class PassCost {
  const PassCost({
    required this.chargeId,
    required this.buyerId,
    required this.plan,
    required this.amountCents,
    required this.state,
    this.expenseId,
    this.canUnsplit = false,
    this.shares = const [],
  });

  final String chargeId;

  /// Who paid it: the signed-in person.
  final String buyerId;
  final PassPlan plan;

  /// What Apple charged, in whole cents.
  final int amountCents;
  final PassCostState state;

  /// The cost in Money, once it is split.
  final String? expenseId;

  /// Whether the split can still be changed or undone: nobody but the
  /// buyer has paid.
  final bool canUnsplit;

  /// Everyone in the split; none until it is split.
  final List<PassShare> shares;

  bool get isOpen => state == PassCostState.open;
  bool get isSplit => state == PassCostState.split;

  /// How many are in the split, the buyer too when they are.
  int get peopleCount => shares.length;

  /// Everyone in it who owes the buyer, or did.
  Iterable<PassShare> get _others =>
      shares.where((share) => share.personId != buyerId);

  int get othersCount => _others.length;
  int get othersPaidCount => _others.where((share) => share.paid).length;

  /// What is still owed on it.
  int get unpaidCents => shares
      .where((share) => !share.paid)
      .fold(0, (sum, share) => sum + share.amountCents);

  /// What each friend owes when it is split evenly, or null when the
  /// shares differ.
  int? get evenEachCents {
    if (shares.isEmpty) return null;
    final each = EvenSplit(totalCents: amountCents, count: shares.length).each;
    return _others.every((share) => share.amountCents == each) ? each : null;
  }

  /// This charge once [amounts], by person, were sent and made [expenseId]:
  /// what the server says next, before it is asked.
  PassCost splitAs(String expenseId, Map<String, int> amounts) => PassCost(
    chargeId: chargeId,
    buyerId: buyerId,
    plan: plan,
    amountCents: amountCents,
    state: PassCostState.split,
    expenseId: expenseId,
    canUnsplit: true,
    shares: [
      for (final MapEntry(:key, :value) in amounts.entries)
        PassShare(personId: key, amountCents: value, paid: key == buyerId),
    ],
  );

  /// This charge once its split was undone.
  PassCost unsplit() => PassCost(
    chargeId: chargeId,
    buyerId: buyerId,
    plan: plan,
    amountCents: amountCents,
    state: PassCostState.open,
  );

  @override
  bool operator ==(Object other) =>
      other is PassCost &&
      other.chargeId == chargeId &&
      other.buyerId == buyerId &&
      other.plan == plan &&
      other.amountCents == amountCents &&
      other.state == state &&
      other.expenseId == expenseId &&
      other.canUnsplit == canUnsplit &&
      listEquals(other.shares, shares);

  @override
  int get hashCode => Object.hash(
    chargeId,
    buyerId,
    plan,
    amountCents,
    state,
    expenseId,
    canUnsplit,
    Object.hashAll(shares),
  );

  @override
  String toString() =>
      'PassCost($chargeId, ${plan.name}, $amountCents, ${state.name}, '
      '$peopleCount in)';
}
