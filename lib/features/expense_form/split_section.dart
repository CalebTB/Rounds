import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'expense_form.dart';
import 'split_tile.dart';

/// "Split evenly between" (MvpExpenseNew, MvpExpenseNewEmpty): the
/// `overline` heading, `space-5` under the event row, then, once an event
/// is picked, everyone as tiles two per row (`AppTileGrid`, as the board's
/// grid lays them) and the share line under them. Until then one line says
/// to pick the event first.
///
/// The share line is the share in `callout-strong` and how many are in, in
/// `text-muted` ("$16.00 each · 6 people"); "Add an amount" with no amount,
/// and "Pick at least one person" with nobody in. Only the share moves as
/// it changes: it ticks into place ("The share rolls to the new split",
/// Settle, `durationFast`), as the board's `mTickA` does.
class SplitSection extends StatelessWidget {
  const SplitSection({super.key, required this.form});

  final ExpenseForm form;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final muted = AppTextStyles.callout.copyWith(color: c.textMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space1,
            AppSpacing.space5,
            AppSpacing.space1,
            AppSpacing.space2,
          ),
          child: Semantics(
            header: true,
            child: Text(
              strings.expenseFormSplitHeading.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        if (form.event == null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
            child: Text(strings.expenseFormPickEventFirst, style: muted),
          )
        else ...[
          AppTileGrid(
            semanticLabel: strings.expenseFormSplitGroupLabel,
            tiles: [
              for (final person in form.people)
                SplitTile(
                  key: ValueKey(person.id),
                  person: person,
                  label: person.id == form.payerId
                      ? strings.expenseFormYou
                      : person.name,
                  picked: form.picked.contains(person.id),
                  onTap: form.saving ? null : () => form.toggle(person.id),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.space3,
              AppSpacing.space1,
              0,
            ),
            child: _ShareLine(form: form, muted: muted),
          ),
        ],
      ],
    );
  }
}

/// "$16.00 each · 6 people", read out when it changes.
class _ShareLine extends StatelessWidget {
  const _ShareLine({required this.form, required this.muted});

  final ExpenseForm form;
  final TextStyle muted;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final count = form.count;
    final cents = form.cents;
    final share = count == 0
        ? strings.expenseFormPickSomeone
        : cents == 0
        ? strings.expenseFormAddAnAmount
        : strings.expenseFormEach(strings.amountWithCents(form.eachCents));
    final people = count > 0 && cents > 0
        ? strings.expenseFormPeopleCount(count)
        : null;
    return Semantics(
      liveRegion: true,
      label: people == null ? share : '$share $people',
      child: ExcludeSemantics(
        // The count goes under the share once the two don't fit a line.
        child: Wrap(
          spacing: AppSpacing.space1,
          crossAxisAlignment: WrapCrossAlignment.end,
          children: [
            TickIn(
              value: share,
              child: Text(
                share,
                style: AppTextStyles.calloutStrong.copyWith(
                  color: context.colors.text,
                ),
              ),
            ),
            if (people != null) Text(people, style: muted),
          ],
        ),
      ),
    );
  }
}
