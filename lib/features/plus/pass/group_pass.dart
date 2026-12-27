import 'package:flutter/foundation.dart';

/// Where a group's Rounds+ stands, as the server's `group_plus` says.
enum PassState {
  /// The group never had it.
  none,

  /// On, inside a period that is paid for.
  active,

  /// Still on, in Apple's days of grace: the last payment didn't go
  /// through and Apple is trying again.
  grace,

  /// It ended, was refunded, or its buyer left during the days of grace.
  lapsed;

  /// Whether the group has Rounds+ now.
  bool get isOn => this == active || this == grace;
}

/// What the buyer pays Apple for.
enum PassPlan { yearly, monthly }

/// A group's Rounds+ pass as one member sees it (plus-1): the server's
/// `group_plus`, and the day the same pass was first bought.
///
/// There is no price in it: the server keeps the plan, never the amount.
@immutable
class GroupPass {
  const GroupPass({
    required this.state,
    this.plan,
    this.buyerId,
    this.buyerName,
    this.isBuyer = false,
    this.buyerInGroup = false,
    this.until,
    this.renews = false,
    this.test = false,
    this.since,
  });

  /// `group_plus`' answer, with [since] read beside it. Throws a
  /// [FormatException] for a state or a plan it doesn't know.
  factory GroupPass.fromJson(Map<String, dynamic> json, {DateTime? since}) =>
      GroupPass(
        state: _named(PassState.values, json['state'] as String?),
        plan: switch (json['plan']) {
          final String plan => _named(PassPlan.values, plan),
          _ => null,
        },
        buyerId: json['buyer_id'] as String?,
        buyerName: json['buyer_name'] as String?,
        isBuyer: json['is_buyer'] as bool,
        buyerInGroup: json['buyer_in_group'] as bool,
        until: switch (json['until']) {
          final String at => DateTime.parse(at),
          _ => null,
        },
        renews: json['renews'] as bool,
        test: json['test'] as bool,
        since: since,
      );

  /// A group that never had Rounds+.
  static const never = GroupPass(state: PassState.none);

  final PassState state;

  /// Null only when the group never had a pass.
  final PassPlan? plan;

  /// Who bought it. Null when there never was one, or once the buyer's
  /// account is gone.
  final String? buyerId;
  final String? buyerName;

  /// Whether the signed-in person bought it.
  final bool isBuyer;

  /// Whether the buyer is still in the group.
  final bool buyerInGroup;

  /// Active: when the paid period ends. Grace: when the days of grace do.
  /// Lapsed: when it ended.
  final DateTime? until;

  /// Whether Apple renews it at [until] and the renewal counts: false once
  /// the buyer has left.
  final bool renews;

  /// Whether the test switch made it, not a purchase.
  final bool test;

  /// When this pass was first bought. Null when there never was one, or in
  /// the moment a pass changes between the phone's two reads.
  final DateTime? since;

  static T _named<T extends Enum>(List<T> values, String? name) =>
      values.firstWhere(
        (value) => value.name == name,
        orElse: () => throw FormatException('not a $T', name),
      );

  @override
  bool operator ==(Object other) =>
      other is GroupPass &&
      other.state == state &&
      other.plan == plan &&
      other.buyerId == buyerId &&
      other.buyerName == buyerName &&
      other.isBuyer == isBuyer &&
      other.buyerInGroup == buyerInGroup &&
      other.until == until &&
      other.renews == renews &&
      other.test == test &&
      other.since == since;

  @override
  int get hashCode => Object.hash(
    state,
    plan,
    buyerId,
    buyerName,
    isBuyer,
    buyerInGroup,
    until,
    renews,
    test,
    since,
  );

  @override
  String toString() =>
      'GroupPass(${state.name}, ${plan?.name}, buyer: $buyerName, '
      'isBuyer: $isBuyer, until: $until, renews: $renews, since: $since)';
}
