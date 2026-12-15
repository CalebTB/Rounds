import 'package:material_ui/material_ui.dart';

import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../expense_form/expense_amount.dart';
import '../money/money_words.dart';

/// "Total" on Split the cost (V2CostSplit): a text field with its label
/// inside, as "What it was for" is. It brings up the phone's own number
/// keyboard and takes the amount as Add expense's does (`ExpenseAmount`):
/// digits and two after the point, at most [maxCents] once it is read.
/// While it is typed in it reads as typed ("120"); away from it, with its
/// cents ("$120.00"), as the board draws it.
///
/// [cents] is the total it opens with; [onChanged] hears each new total,
/// in whole cents.
class SplitTotalField extends StatefulWidget {
  const SplitTotalField({
    super.key,
    required this.cents,
    required this.onChanged,
    required this.maxCents,
    this.enabled = true,
  });

  final int cents;
  final ValueChanged<int> onChanged;
  final int? Function() maxCents;
  final bool enabled;

  @override
  State<SplitTotalField> createState() => _SplitTotalFieldState();
}

class _SplitTotalFieldState extends State<SplitTotalField> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  late final _formatter = ExpenseAmount.formatter(maxCents: widget.maxCents);
  late int _cents = widget.cents;
  bool _shownOnce = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The strings are known from here on.
    if (!_shownOnce) {
      _shownOnce = true;
      _controller.text = _shown();
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// The total away from the field: with its cents, or nothing.
  String _shown() =>
      _cents == 0 ? '' : AppLocalizations.of(context).amountWithCents(_cents);

  void _focusChanged() {
    final text = _focus.hasFocus
        ? (_cents == 0 ? '' : ExpenseAmount.typedOf(_cents))
        : _shown();
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _typed(String text) {
    _cents = ExpenseAmount.centsOf(text);
    widget.onChanged(_cents);
  }

  @override
  Widget build(BuildContext context) => AppTextField(
    label: AppLocalizations.of(context).splitTotalLabel,
    controller: _controller,
    focusNode: _focus,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    textInputAction: TextInputAction.done,
    inputFormatters: [_formatter],
    enabled: widget.enabled,
    onChanged: _typed,
    valueMovesLayout: false,
  );
}
