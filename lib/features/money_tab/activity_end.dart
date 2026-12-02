import 'package:flutter/foundation.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/balance.dart';
import '../money/money_words.dart';

/// The chip at the end of an Activity row (MvpMoney, MvpMoneySquare,
/// Motion 16): where the signed-in person stands with one cost.
///
///   * nothing left between you and it: "Paid", `mint` with its check;
///   * you paid, and one person still owes you on it: "Sam owes $12",
///     `sunny`; several: "4 owe $64", what they owe together (Motion 16's
///     chip);
///   * someone else paid, and you still owe your share: "You owe $18",
///     `coral`.
@immutable
class ActivityEnd {
  const ActivityEnd._(this.label, this.tone, {this.check = false});

  /// The end of [item] for [me]. [nameOf] gives a person's first name by
  /// their id.
  factory ActivityEnd.of(
    ActivityItem item, {
    required String me,
    required String Function(String personId) nameOf,
    required AppLocalizations strings,
  }) {
    final paid = ActivityEnd._(
      strings.moneyTabActivityPaid,
      AppChipTone.positive,
      check: true,
    );
    if (item.payerId == me) {
      if (item.owedToMeCents <= 0) return paid;
      final owing = [
        for (final id in item.unpaidPersonIds)
          if (id != me) id,
      ];
      final amount = strings.amount(item.owedToMeCents);
      return ActivityEnd._(
        owing.length == 1
            ? strings.moneyTabActivityOwes(nameOf(owing.single), amount)
            : strings.moneyTabActivityOweCount(owing.length, amount),
        AppChipTone.pending,
      );
    }
    if (item.youOweCents > 0) {
      return ActivityEnd._(
        strings.moneyTabActivityYouOwe(strings.amount(item.youOweCents)),
        AppChipTone.needsYou,
      );
    }
    return paid;
  }

  final String label;
  final AppChipTone tone;

  /// "Paid" carries the check, so it differs by shape too (Chip README).
  final bool check;

  @override
  bool operator ==(Object other) =>
      other is ActivityEnd &&
      other.label == label &&
      other.tone == tone &&
      other.check == check;

  @override
  int get hashCode => Object.hash(label, tone, check);
}
