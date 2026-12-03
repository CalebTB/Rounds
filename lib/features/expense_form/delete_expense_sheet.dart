import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// Asks before a cost is deleted, from Change an expense's Delete expense
/// row: "Delete this expense?", what that means in `callout` and
/// `text-muted`, then, `space-4` under it, a `danger` Delete over a ghost
/// Keep it, `space-2` apart, as the house's ask-first sheets draw them
/// (MvpEditCancel, Edit event's discard sheet). No board draws it.
///
/// Completes with true for Delete; false for Keep it or any other way out
/// of the sheet, which leaves the cost as it is.
Future<bool> askToDeleteExpense(BuildContext context) async {
  final strings = AppLocalizations.of(context);
  final delete = await showAppSheet<bool>(
    context: context,
    title: strings.expenseFormDeleteTitle,
    builder: (_) => const _DeleteBody(),
  );
  return delete ?? false;
}

class _DeleteBody extends StatelessWidget {
  const _DeleteBody();

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        Text(
          strings.expenseFormDeleteNote,
          style: AppTextStyles.callout.copyWith(
            color: context.colors.textMuted,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            AppButton(
              label: strings.expenseFormDeleteConfirm,
              tone: AppButtonTone.danger,
              onPressed: () => navigator.pop(true),
            ),
            AppButton(
              label: strings.expenseFormDeleteKeep,
              size: AppButtonSize.medium,
              tone: AppButtonTone.ghost,
              onPressed: () => navigator.pop(false),
            ),
          ],
        ),
      ],
    );
  }
}
