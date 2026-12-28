import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/cost_kind.dart';
import '../money/expense.dart';
import '../money/group_plus_now.dart';
import '../money/pass_cost_words.dart';

/// The `footnote` line under Who's in. On an event's cost, who can change
/// it:
///   * someone else paid: "Only Jordan can change this expense, and only
///     until someone pays their share." (MvpExpense);
///   * you paid and someone has paid you: "Two friends have paid, so this
///     expense can't be changed or deleted any more." (MvpExpenseMine);
///   * you paid and nobody has yet: "Only you can change this expense, …",
///     in MvpExpense's words, as no board draws it.
///
/// On a Rounds+ pass's, "Everyone has Rounds+, paid or not." for whoever
/// bought it, while the group has it (V2PlusCost), and nothing for the rest
/// (V2PlusCostMember).
class ExpenseFooter extends StatelessWidget {
  const ExpenseFooter({
    super.key,
    required this.expense,
    required this.mine,
    required this.payerName,
    required this.groupId,
  });

  final Expense expense;

  /// Whether the signed-in person paid it.
  final bool mine;
  final String payerName;

  /// The group it is in; null inside a one-off.
  final String? groupId;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (expense.kind == CostKind.pass) {
      if (!mine) return const SizedBox.shrink();
      return GroupPlusNow(
        groupId: groupId,
        builder: (context, hasPlus) => hasPlus
            ? _line(context, strings.passCostEveryone)
            : const SizedBox.shrink(),
      );
    }
    final paidYou = expense.shares
        .where((s) => s.personId != expense.payerId && s.paid)
        .length;
    return _line(
      context,
      !mine
          ? strings.expenseScreenOnlyPayer(payerName)
          : expense.locked
          ? strings.expenseScreenLocked(paidYou)
          : strings.expenseScreenOnlyYou,
    );
  }

  static Widget _line(BuildContext context, String words) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.space4,
      AppSpacing.space2,
      AppSpacing.space4,
      0,
    ),
    child: Text(
      words,
      style: AppTextStyles.footnote.copyWith(color: context.colors.textMuted),
    ),
  );
}
