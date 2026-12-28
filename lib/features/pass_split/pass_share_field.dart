import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../expense_form/expense_amount.dart';
import '../money/money_words.dart';
import '../split/share_swap.dart';

/// One person's amount on the split screen's list (V2PlusSplitUneven): a
/// `bg` box with a 1px `fill` edge and `radius-sm` corners, the amount in
/// `body-strong` at its end, and a 2px `text` ring while it is typed in.
///
/// It is typed on the phone's own number keyboard, by the rules every
/// amount is (`ExpenseAmount`), up to [maxCents]. Picked, the first key
/// starts the amount again. [onTyped] hears each change; an amount changed
/// by someone else's swaps in place (Motion 70). A real field lies over the
/// words, unseen, `tap-min` tall, and a screen reader finds it, named
/// [label].
class PassShareField extends StatefulWidget {
  const PassShareField({
    super.key,
    required this.label,
    required this.cents,
    required this.maxCents,
    required this.onTyped,
  });

  final String label;
  final int cents;
  final int maxCents;
  final ValueChanged<int> onTyped;

  @override
  State<PassShareField> createState() => _PassShareFieldState();
}

class _PassShareFieldState extends State<PassShareField> {
  late final _typed = TextEditingController(
    text: ExpenseAmount.typedOf(widget.cents),
  );
  final _focus = FocusNode();
  late final _formatter = ExpenseAmount.formatter(
    maxCents: () => widget.maxCents,
  );

  /// Whether a key was pressed since it was picked: until then it reads as
  /// it did.
  bool _typing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(PassShareField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focus.hasFocus) _rest();
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_focusChanged)
      ..dispose();
    _typed.dispose();
    super.dispose();
  }

  void _focusChanged() {
    setState(() {
      _typing = false;
      _rest();
      if (_focus.hasFocus) {
        _typed.selection = TextSelection(
          baseOffset: 0,
          extentOffset: _typed.text.length,
        );
      }
    });
  }

  /// The words of the amount as it stands.
  void _rest() {
    final text = ExpenseAmount.typedOf(widget.cents);
    if (_typed.text != text) _typed.text = text;
  }

  void _onChanged(String text) {
    setState(() => _typing = true);
    widget.onTyped(ExpenseAmount.centsOf(text));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final style = AppTextStyles.bodyStrong.copyWith(color: c.text);
    final typed = _typed.text;
    final focused = _focus.hasFocus;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.bg,
              borderRadius: BorderRadius.circular(AppRadii.radiusSm),
              border: focused
                  ? Border.all(color: c.text, width: Hairlines.ring)
                  : Border.all(color: c.fill),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: PassSplitAmounts.shareBoxWidth,
                minHeight: PassSplitAmounts.shareBoxHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space3,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  widthFactor: 1,
                  heightFactor: 1,
                  // Typed, the words follow each key; otherwise they swap.
                  child: _typing
                      ? ExcludeSemantics(
                          child: Text(
                            strings.expenseFormAmountTyping(
                              typed.isEmpty ? '0' : typed,
                            ),
                            style: style,
                          ),
                        )
                      : ShareSwap(
                          text: strings.amountWithCents(widget.cents),
                          style: style,
                        ),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0,
              alwaysIncludeSemantics: true,
              child: Semantics(
                label: widget.label,
                child: Material(
                  type: MaterialType.transparency,
                  child: TextField(
                    controller: _typed,
                    focusNode: _focus,
                    onChanged: _onChanged,
                    onTapOutside: (_) => _focus.unfocus(),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    enableSuggestions: false,
                    enableInteractiveSelection: false,
                    inputFormatters: [_formatter],
                    showCursor: false,
                    expands: true,
                    maxLines: null,
                    style: style,
                    decoration: const InputDecoration.collapsed(hintText: null),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
