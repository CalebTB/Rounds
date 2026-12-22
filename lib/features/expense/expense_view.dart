import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../bring/screen/opened_glow.dart';
import '../crew/crew_group.dart';
import '../money/expense.dart';
import '../money/money_nudge_link.dart';
import '../money/money_words.dart';
import 'expense_person_row.dart';

/// One cost once it has loaded (MvpExpense, MvpExpenseMine): what it was
/// for in `title-1`, its event and who paid in `callout` ("Friendsgiving ·
/// Jordan paid", "Pizza night · You paid"), the hero card with the whole
/// amount in `amount` and "Split evenly between 6 · $16.00 each", then
/// Who's in: the payer first, you, those who have paid, then those who
/// still owe (`ExpensePersonRow`). Under the list, one `footnote` line says
/// who can change it:
///   * someone else paid: "Only Jordan can change this expense, and only
///     until someone pays their share." (MvpExpense);
///   * you paid and someone has paid you: "Two friends have paid, so this
///     expense can't be changed or deleted any more." (MvpExpenseMine);
///   * you paid and nobody has yet: "Only you can change this expense, …",
///     in MvpExpense's words, as no board draws it.
///
/// When you paid, each row that still owes has Nudge, opening Owed to you
/// with them in the same tab (`MoneyNudgeLink`), off while offline.
class ExpenseView extends StatelessWidget {
  const ExpenseView({
    super.key,
    required this.expense,
    required this.crew,
    required this.me,
    required this.nudgedAt,
    required this.tabRoot,
    this.summaryGlows = false,
  });

  final Expense expense;
  final CrewGroup crew;

  /// Who is signed in.
  final String me;

  /// When you last nudged a person about money, by their id.
  final DateTime? Function(String personId) nudgedAt;

  /// The root path of the tab the screen is in, where Nudge opens Owed to
  /// you.
  final String tabRoot;

  /// Whether what it was for and the amount glow once, as when a grey line
  /// in the event's chat opened it (Motion 52, `OpenedGlow`).
  final bool summaryGlows;

  /// Everyone in, in the boards' order: the payer, you, those who have
  /// paid, then those who still owe.
  static List<ExpenseShare> inOrder(Expense expense, String me) {
    int rank(ExpenseShare share) => share.personId == expense.payerId
        ? 0
        : share.personId == me
        ? 1
        : share.paid
        ? 2
        : 3;
    final shares = [...expense.shares];
    final places = {for (var i = 0; i < shares.length; i++) shares[i]: i};
    shares.sort((a, b) {
      final byRank = rank(a).compareTo(rank(b));
      return byRank != 0 ? byRank : places[a]!.compareTo(places[b]!);
    });
    return shares;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final mine = expense.payerId == me;
    String nameOf(String id) =>
        expense.shareOf(id)?.name ??
        crew.member(id)?.firstName ??
        strings.santaSomeoneWhoLeft;
    final paidYou = expense.shares
        .where((s) => s.personId != expense.payerId && s.paid)
        .length;
    final footer = !mine
        ? strings.expenseScreenOnlyPayer(nameOf(expense.payerId))
        : expense.locked
        ? strings.expenseScreenLocked(paidYou)
        : strings.expenseScreenOnlyYou;
    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.space6),
      children: [
        ContentMargins(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space2),
                child: OpenedGlow(
                  glows: summaryGlows,
                  radius: AppRadii.radiusLg,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.space1,
                          0,
                          AppSpacing.space1,
                          AppSpacing.space1,
                        ),
                        child: Semantics(
                          header: true,
                          child: WidestWordFits(
                            child: Text(
                              expense.note,
                              style: AppTextStyles.title1.copyWith(
                                color: c.text,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.space1,
                          0,
                          AppSpacing.space1,
                          AppSpacing.space4,
                        ),
                        child: WidestWordFits(
                          child: Text(
                            mine
                                ? strings.expenseScreenDetailYou(
                                    expense.eventTitle,
                                  )
                                : strings.expenseScreenDetail(
                                    expense.eventTitle,
                                    nameOf(expense.payerId),
                                  ),
                            style: AppTextStyles.callout.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ),
                      ),
                      AppCard(
                        kind: AppCardKind.hero,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            OneWordFits(
                              strings.amountWithCents(expense.amountCents),
                              style: AppTextStyles.amount.copyWith(
                                color: c.text,
                              ),
                            ),
                            WidestWordFits(
                              child: Text(
                                strings.expenseScreenSplit(
                                  expense.splitCount,
                                  strings.amountWithCents(expense.eachCents),
                                ),
                                style: AppTextStyles.callout.copyWith(
                                  color: c.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space5),
                child: AppListGroup(
                  label: strings.expenseScreenWhosIn,
                  children: [
                    for (final share in inOrder(expense, me))
                      ExpensePersonRow(
                        key: ValueKey(share.personId),
                        share: share,
                        name: nameOf(share.personId),
                        isPayer: share.personId == expense.payerId,
                        isYou: share.personId == me,
                        crew: crew,
                        nudge: mine && !share.paid
                            ? MoneyNudgeLink(
                                tabRoot: tabRoot,
                                personId: share.personId,
                                name: nameOf(share.personId),
                                nudgedAt: nudgedAt(share.personId),
                              )
                            : null,
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space4,
                  AppSpacing.space2,
                  AppSpacing.space4,
                  0,
                ),
                child: Text(
                  footer,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
