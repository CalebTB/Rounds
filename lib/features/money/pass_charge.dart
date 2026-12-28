import 'package:flutter/foundation.dart';

import '../plus/pass/group_pass.dart';

/// The charge of Apple's a pass's cost shares out: "Yearly · Sam paid Apple
/// on Jan 9" (plus-3).
@immutable
class PassCharge {
  const PassCharge({required this.plan, required this.chargedAt});

  final PassPlan plan;

  /// When Apple charged it, in UTC. The cost itself is from when it was
  /// split.
  final DateTime chargedAt;

  @override
  bool operator ==(Object other) =>
      other is PassCharge && other.plan == plan && other.chargedAt == chargedAt;

  @override
  int get hashCode => Object.hash(plan, chargedAt);
}
