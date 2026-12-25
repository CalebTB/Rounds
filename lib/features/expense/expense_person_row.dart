import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../money/balance_opener.dart';
import '../money/balance_side.dart';
import '../money/expense.dart';
import '../money/money_face.dart';
import '../money/money_nudge_link.dart';
import '../money/money_words.dart';

/// One person in a cost, under Who's in (MvpExpense, MvpExpenseMine):
/// their face, their first name ("You" for yourself), and how they stand:
///   * the payer: "Paid for it", a quiet chip;
///   * someone whose share is paid: "Paid", mint, with its check;
///   * someone who still owes it: "Owes $16" at the end in `callout` and
///     `text-muted`; or, when you paid ([nudge] given), "Owes $12" as the
///     row's second line and Nudge at its end.
///
/// A row with Nudge opens Owed to you with them, where Mark as paid is, as
/// a balance's row does (`balanceOpener`), with no chevron. The others
/// aren't tappable: the boards link none of them.
class ExpensePersonRow extends ConsumerWidget {
  const ExpensePersonRow({
    super.key,
    required this.share,
    required this.name,
    required this.isPayer,
    required this.isYou,
    required this.crew,
    this.nudge,
  });

  final ExpenseShare share;

  /// Their first name.
  final String name;
  final bool isPayer;
  final bool isYou;
  final CrewGroup crew;

  /// Nudge for them, when you paid and they still owe their share.
  final MoneyNudgeLink? nudge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final owes = strings.expenseScreenOwes(strings.amount(share.amountCents));
    final nudging = nudge;
    final Widget trailing;
    String? subtitle;
    if (isPayer) {
      trailing = AppChip(label: strings.expenseScreenPaidForIt, compact: true);
    } else if (share.paid) {
      trailing = AppChip(
        label: strings.expenseScreenPaid,
        tone: AppChipTone.positive,
        compact: true,
        showCheck: true,
      );
    } else if (nudging != null) {
      subtitle = owes;
      trailing = nudging;
    } else {
      trailing = Text(
        owes,
        style: AppTextStyles.callout.copyWith(color: c.textMuted),
      );
    }
    final row = AppListRow(
      title: isYou ? strings.expenseScreenYou : name,
      subtitle: subtitle,
      leading: ExcludeSemantics(
        child: MoneyFace(personId: share.personId, name: name, crew: crew),
      ),
      trailing: trailing,
    );
    if (share.paid || nudging == null) return row;
    // A tap on Nudge goes to it alone, never to the row under it.
    return TapSlopScope(
      child: Pressable(
        onTap: balanceOpener(
          context,
          ref,
          tabRoot: nudging.tabRoot,
          personId: nudging.personId,
          side: BalanceSide.owedToYou,
        ),
        child: row,
      ),
    );
  }
}
