import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/limits_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../expense_form/expense_amount.dart';
import 'cost_amount_field.dart';
import 'event_form.dart';

/// Opens the Cost per person sheet over the form (money-1, Build 1):
/// "Cost per person", a line under it, the amount with the keyboard up
/// (`CostAmountField`), Done, and, once there is a cost, Remove. It rises
/// as every Rounds sheet does (Motion 10). No board draws the sheet; the
/// row it opens from is V2CostCreate's.
///
/// Done sets what was typed on [form]; $0.00 takes it away, as Remove
/// does. Closed any other way, the form keeps what it had.
Future<void> showCostPerPersonSheet(BuildContext context, EventForm form) {
  final strings = AppLocalizations.of(context);
  return showAppSheet<void>(
    context: context,
    title: strings.eventFormCostLabel,
    subtitle: strings.eventCostSheetNote,
    builder: (_) => CostPerPersonPicker(form: form),
  );
}

/// The sheet's amount and its buttons.
class CostPerPersonPicker extends ConsumerStatefulWidget {
  const CostPerPersonPicker({super.key, required this.form});

  final EventForm form;

  @override
  ConsumerState<CostPerPersonPicker> createState() =>
      _CostPerPersonPickerState();
}

class _CostPerPersonPickerState extends ConsumerState<CostPerPersonPicker> {
  late final _amount = TextEditingController(
    text: switch (widget.form.costPerHeadCents) {
      final cents? => ExpenseAmount.typedOf(cents),
      null => '',
    },
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _done() {
    widget.form.pickCostPerHead(ExpenseAmount.centsOf(_amount.text));
    Navigator.of(context).pop();
  }

  void _remove() {
    widget.form.pickCostPerHead(null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space4,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
          child: CostAmountField(
            controller: _amount,
            maxCents: () => ref.read(moneyLimitsProvider).value?.amountMaxCents,
            onDone: _done,
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.space2,
          children: [
            AppButton(label: strings.eventCostSheetDone, onPressed: _done),
            if (widget.form.costPerHeadCents != null)
              AppButton(
                label: strings.eventCostSheetRemove,
                size: AppButtonSize.medium,
                tone: AppButtonTone.ghost,
                onPressed: _remove,
              ),
          ],
        ),
      ],
    );
  }
}
