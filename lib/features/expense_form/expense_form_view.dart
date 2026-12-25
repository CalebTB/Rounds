import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/connectivity/connectivity_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'expense_amount_field.dart';
import 'expense_form.dart';
import 'split_section.dart';

/// Add expense's one form (MvpExpenseNew, MvpExpenseNewEmpty), spaced as
/// the boards space it: "You paid" and the amount `space-3` under the bar,
/// "What was it for?" `space-4` under that, the Event row `space-3` under
/// that, then "Split evenly between". Changing a cost ends in the Delete
/// expense row ([onDelete]), as Edit event ends in Cancel event; no board
/// draws it.
///
/// While the phone is offline the offline banner sits above it all; Add
/// can still be pressed, and says so if it can't get through.
///
/// The screen's `PinnedActionBody` scrolls it. The amount and the note
/// follow their own text; the Event row and the split redraw with the
/// form.
class ExpenseFormView extends ConsumerWidget {
  const ExpenseFormView({
    super.key,
    required this.form,
    required this.onPickEvent,
    this.onDelete,
  });

  final ExpenseForm form;

  /// Opens Which event?; null inside a one-off, whose event stays.
  final VoidCallback? onPickEvent;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final limits = ref.watch(moneyLimitsProvider).value;
    final online = ref.watch(isOnlineProvider).value ?? true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Unfold(
          open: !online,
          child: const Padding(
            padding: EdgeInsets.only(top: AppSpacing.space2),
            child: OfflineBanner.offline(),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space3),
          child: ExpenseAmountField(
            controller: form.amount,
            maxCents: () => ref.read(moneyLimitsProvider).value?.amountMaxCents,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space4),
          child: AppTextField(
            label: strings.expenseFormNoteLabel,
            controller: form.note,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            maxLength: limits?.noteMaxLength,
            valueMovesLayout: false,
          ),
        ),
        ListenableBuilder(
          listenable: form,
          builder: (context, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.space3),
                child: AppListGroup(
                  children: [
                    AppListRow(
                      kind: AppListRowKind.setting,
                      title: strings.expenseFormEventLabel,
                      trailing: TickIn(
                        value: form.event?.id,
                        child: AppRowValue(
                          form.event?.title ?? strings.expenseFormPickAnEvent,
                        ),
                      ),
                      onTap: form.saving ? null : onPickEvent,
                    ),
                  ],
                ),
              ),
              SplitSection(form: form),
            ],
          ),
        ),
        if (onDelete case final delete?)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space5),
            child: AppListGroup(
              children: [
                AppListRow(
                  kind: AppListRowKind.setting,
                  destructive: true,
                  title: strings.expenseFormDelete,
                  onTap: delete,
                ),
              ],
            ),
          ),
      ],
    );
  }
}
