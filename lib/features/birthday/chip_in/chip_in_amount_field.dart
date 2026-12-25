import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/widgets.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../expense_form/expense_amount.dart';
import '../../money/money_words.dart';

/// An amount in a labelled field, as the chip-in's boards draw it
/// (V2BdayChipInNew's Target, V2BdayChipInPay's Your amount): the field
/// every form has, its value in `body-strong`, reading "$220.00" at rest.
///
/// Tapped, it brings up the phone's own number keyboard and reads as typed
/// ("220", "12.5"), by Add expense's rules (`ExpenseAmount`): digits, one
/// point, two digits after it, never more than [maxCents] once that is
/// known (`expense_amount_max_cents`, Decided 3). [cents] holds what it
/// says in whole cents, 0 while it is empty.
class ChipInAmountField extends StatefulWidget {
  const ChipInAmountField({
    super.key,
    required this.label,
    required this.cents,
    required this.maxCents,
    this.autofocus = false,
    this.textInputAction = TextInputAction.done,
  });

  final String label;
  final ValueNotifier<int> cents;
  final int? Function() maxCents;
  final bool autofocus;
  final TextInputAction textInputAction;

  @override
  State<ChipInAmountField> createState() => _ChipInAmountFieldState();
}

class _ChipInAmountFieldState extends State<ChipInAmountField> {
  final _focus = FocusNode();
  final _text = TextEditingController();
  late final TextInputFormatter _formatter = ExpenseAmount.formatter(
    maxCents: widget.maxCents,
  );

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
    _text.addListener(_typed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_focus.hasFocus) _showAtRest();
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  /// While typing, what is typed is the amount.
  void _typed() {
    if (_focus.hasFocus) widget.cents.value = ExpenseAmount.centsOf(_text.text);
  }

  /// Typing shows the amount as it is typed; at rest, with its cents.
  void _focusChanged() {
    if (_focus.hasFocus) {
      final cents = widget.cents.value;
      _set(cents == 0 ? '' : ExpenseAmount.typedOf(cents));
    } else {
      _showAtRest();
    }
  }

  void _showAtRest() {
    final cents = widget.cents.value;
    _set(cents == 0 ? '' : AppLocalizations.of(context).amountWithCents(cents));
  }

  void _set(String text) => _text.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      label: widget.label,
      controller: _text,
      focusNode: _focus,
      autofocus: widget.autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: widget.textInputAction,
      autocorrect: false,
      enableSuggestions: false,
      inputFormatters: [_formatter],
    );
  }
}
