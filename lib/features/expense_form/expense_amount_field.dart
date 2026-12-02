import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/code_entry/code_caret.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';
import 'expense_amount.dart';

/// "You paid" and the amount, in the middle of the form (MvpExpenseNew,
/// Motion 16): an `overline` in `text-muted`, `space-1` over the amount in
/// `amount`, `text-subtle` at $0.00 and `text` once there is one, the ink
/// easing in `durationFast`.
///
/// Tapping it brings up the phone's own number keyboard ("Keyboard rises
/// for the amount", Phone): one real field lies over it, unseen, as the
/// sign-in code's does (`AppCodeEntry`), and a screen reader finds that
/// field, named "Amount you paid". While the keyboard is up the amount
/// reads as typed ("$96", "$12.5") with the caret after it; once it goes
/// it reads with its cents ("$96.00"). The amount never changes size as it
/// is typed; a word too wide for the line at the largest text shrinks to
/// fit it, as every one-word line does.
///
/// [controller] holds the amount as typed (`ExpenseAmount`); [maxCents]
/// is the most it takes, once `expense_amount_max_cents` is read.
class ExpenseAmountField extends StatefulWidget {
  const ExpenseAmountField({
    super.key,
    required this.controller,
    required this.maxCents,
    this.focusNode,
    this.enabled = true,
  });

  final TextEditingController controller;
  final int? Function() maxCents;
  final FocusNode? focusNode;
  final bool enabled;

  @override
  State<ExpenseAmountField> createState() => _ExpenseAmountFieldState();
}

class _ExpenseAmountFieldState extends State<ExpenseAmountField> {
  FocusNode? _ownFocus;

  FocusNode get _focus => widget.focusNode ?? (_ownFocus ??= FocusNode());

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
    _ownFocus?.dispose();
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
    return Stack(
      children: [
        ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space1,
            children: [
              Text(
                strings.expenseFormYouPaid.toUpperCase(),
                textAlign: TextAlign.center,
                style: AppTextStyles.overline.copyWith(color: c.textMuted),
              ),
              Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _Amount(text: shown, filled: cents > 0, caret: typing),
                ),
              ),
            ],
          ),
        ),
        Positioned.fill(child: _field(strings)),
      ],
    );
  }

  /// The one real field, over the amount and unseen. It takes the taps,
  /// the keyboard and the screen reader.
  Widget _field(AppLocalizations strings) {
    return Opacity(
      opacity: 0,
      alwaysIncludeSemantics: true,
      child: Semantics(
        label: strings.expenseFormAmountLabel,
        child: Material(
          type: MaterialType.transparency,
          child: TextField(
            controller: widget.controller,
            focusNode: _focus,
            enabled: widget.enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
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
    );
  }
}

/// The amount's words and, while it is typed, the blinking caret after
/// them, as tall as the words.
class _Amount extends StatelessWidget {
  const _Amount({
    required this.text,
    required this.filled,
    required this.caret,
  });

  final String text;
  final bool filled;
  final bool caret;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ease = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return IntrinsicHeight(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: ComponentAmounts.amountCaretGap,
        children: [
          KeptTween<Color?>(
            tween: ColorTween(end: filled ? c.text : c.textSubtle),
            duration: ease.duration,
            curve: ease.curve,
            builder: (context, ink, _) => Text(
              text,
              maxLines: 1,
              softWrap: false,
              style: AppTextStyles.amount.copyWith(color: ink),
            ),
          ),
          if (caret) const CodeCaret(),
        ],
      ),
    );
  }
}
