import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/code_entry/code_caret.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../expense_form/expense_amount.dart';
import '../money/money_words.dart';

/// The Cost per person sheet's amount (money-1): Add expense's amount
/// field (`ExpenseAmountField`, Motion 16) as it reads and types, with
/// its own heading, "Each person", in place of "You paid", which an
/// estimate isn't. The same rules type it (`ExpenseAmount`), up to
/// `expense_amount_max_cents`.
///
/// An `overline` in `text-muted`, `space-1` over the amount in `amount`,
/// `text-subtle` at $0.00 and `text` once there is one, the ink easing in
/// `durationFast`. The keyboard comes up as the sheet opens: one real
/// field lies over the amount, unseen, and a screen reader finds it,
/// named "Cost per person". While it is up the amount reads as typed with
/// the caret after it; once it goes it reads with its cents. The amount
/// never changes size as it is typed; one too wide shrinks to fit.
class CostAmountField extends StatefulWidget {
  const CostAmountField({
    super.key,
    required this.controller,
    required this.maxCents,
    this.onDone,
  });

  final TextEditingController controller;
  final int? Function() maxCents;

  /// The keyboard's done key.
  final VoidCallback? onDone;

  @override
  State<CostAmountField> createState() => _CostAmountFieldState();
}

class _CostAmountFieldState extends State<CostAmountField> {
  final FocusNode _focus = FocusNode();

  late final _formatter = ExpenseAmount.formatter(maxCents: widget.maxCents);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
    _focus.addListener(_changed);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _focus.removeListener(_changed);
    _focus.dispose();
    super.dispose();
  }

  void _changed() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final typed = widget.controller.text;
    final cents = ExpenseAmount.centsOf(typed);
    final typing = _focus.hasFocus;
    final shown = typing
        ? strings.expenseFormAmountTyping(typed.isEmpty ? '0' : typed)
        : strings.amountWithCents(cents);
    final ease = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return Stack(
      children: [
        ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              Text(
                strings.eventCostSheetAmountLabel.toUpperCase(),
                textAlign: TextAlign.center,
                style: AppTextStyles.overline.copyWith(color: c.textMuted),
              ),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: IntrinsicHeight(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: ComponentAmounts.amountCaretGap,
                      children: [
                        KeptTween<Color?>(
                          tween: ColorTween(
                            end: cents > 0 ? c.text : c.textSubtle,
                          ),
                          duration: ease.duration,
                          curve: ease.curve,
                          builder: (context, ink, _) => Text(
                            shown,
                            maxLines: 1,
                            softWrap: false,
                            style: AppTextStyles.amount.copyWith(color: ink),
                          ),
                        ),
                        if (typing) const CodeCaret(),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(
          child: Opacity(
            opacity: 0,
            alwaysIncludeSemantics: true,
            child: Semantics(
              label: strings.eventFormCostLabel,
              child: Material(
                type: MaterialType.transparency,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => widget.onDone?.call(),
                  autocorrect: false,
                  enableSuggestions: false,
                  enableInteractiveSelection: false,
                  inputFormatters: [_formatter],
                  showCursor: false,
                  expands: true,
                  maxLines: null,
                  style: AppTextStyles.amount,
                  decoration: const InputDecoration.collapsed(hintText: null),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
