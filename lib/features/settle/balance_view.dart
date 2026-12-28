import 'package:flutter/foundation.dart';

import '../../core/widgets/widgets.dart';
import '../money/balance.dart';
import '../money/cost_kind.dart';
import '../money/pay_links.dart';
import 'balance_tab.dart';

/// What Settle up's and Owed to you's page shows, once it has loaded.
@immutable
class BalanceView {
  const BalanceView({
    required this.personId,
    required this.name,
    required this.color,
    required this.items,
    required this.nudgedAt,
    required this.links,
    required this.online,
    required this.tab,
    this.groupId,
    this.groupName,
  });

  final String personId;

  /// Their first name.
  final String name;
  final AvatarColor color;

  /// The unpaid shares on this side, newest cost first; never empty.
  final List<BalanceItem> items;

  /// When the signed-in person last nudged them, from the overview.
  final DateTime? nudgedAt;

  /// Their pay links: Settle up's only.
  final PayLinks? links;

  /// Whether the phone is online: Mark as paid, Nudge, Open and Copy are
  /// off while it isn't (Caleb, Dec 1).
  final bool online;

  /// The tab it sits in.
  final BalanceTab tab;

  /// The group it is counted in; both null inside a one-off.
  final String? groupId;
  final String? groupName;

  /// Whether a share here is a Rounds+ pass's.
  bool get hasPass => items.any((item) => item.kind == CostKind.pass);

  /// Everything on this side, in cents.
  int get cents => items.fold(0, (sum, item) => sum + item.shareCents);
}
