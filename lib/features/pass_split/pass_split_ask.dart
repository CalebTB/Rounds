import 'package:flutter/foundation.dart';

import '../plus/pass/group_pass.dart';

/// A charge the signed-in person hasn't said yet whether to split
/// (`pass_split_asks`): on Home, a renewal (V2PlusRenewAsk).
@immutable
class PassSplitAsk {
  const PassSplitAsk({
    required this.chargeId,
    required this.groupId,
    required this.plan,
    required this.amountCents,
    required this.chargedAt,
    required this.renewal,
    this.lastPersonIds = const [],
    this.lastPeopleCount = 0,
  });

  final String chargeId;
  final String groupId;
  final PassPlan plan;

  /// What Apple charged, in whole cents.
  final int amountCents;
  final DateTime chargedAt;

  /// Whether the same pass was paid for before. The first time is asked
  /// about on the thank-you, not on Home (Decided 30).
  final bool renewal;

  /// Who shared it last time and is still in the group, the buyer too when
  /// they were in it. Empty when last time wasn't split.
  final List<String> lastPersonIds;

  /// How many shared it last time, those who left since counted; 0 when it
  /// wasn't split.
  final int lastPeopleCount;

  @override
  bool operator ==(Object other) =>
      other is PassSplitAsk &&
      other.chargeId == chargeId &&
      other.groupId == groupId &&
      other.plan == plan &&
      other.amountCents == amountCents &&
      other.chargedAt == chargedAt &&
      other.renewal == renewal &&
      listEquals(other.lastPersonIds, lastPersonIds) &&
      other.lastPeopleCount == lastPeopleCount;

  @override
  int get hashCode => Object.hash(
    chargeId,
    groupId,
    plan,
    amountCents,
    chargedAt,
    renewal,
    Object.hashAll(lastPersonIds),
    lastPeopleCount,
  );
}
