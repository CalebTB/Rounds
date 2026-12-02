import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/money_words.dart';

/// The Money tab's two totals (MvpMoney): what you owe everyone, in
/// `text`, and what everyone owes you, in `mint-ink`, side by side, each
/// in `title-2` over its `footnote` words, on a `surface` card with
/// `radius-md`, `space-3` by `space-4` padding and `space-2` between them.
///
/// A total rolls to its new amount when it changes (Motion 11 · Amount
/// stepper; Motion 6 and 16, "Totals roll"; `TickIn`). An amount too wide
/// for its half at the largest text shrinks to fit rather than break
/// (`OneWordFits`).
///
/// [MoneyTotals.skeleton] is the two cards on their way: the same cards,
/// their words drawn as blocks at the size "$0" and theirs take.
class MoneyTotals extends StatelessWidget {
  const MoneyTotals({
    super.key,
    required this.youOweCents,
    required this.owedToYouCents,
  }) : held = false;

  const MoneyTotals.skeleton({super.key})
    : youOweCents = 0,
      owedToYouCents = 0,
      held = true;

  final int youOweCents;
  final int owedToYouCents;
  final bool held;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space2,
        children: [
          Expanded(
            child: _Total(
              amount: strings.amount(youOweCents),
              ink: c.text,
              words: strings.moneyTabYouOweTotal,
              held: held,
            ),
          ),
          Expanded(
            child: _Total(
              amount: strings.amount(owedToYouCents),
              ink: c.mintInk,
              words: strings.moneyTabOwedTotal,
              held: held,
            ),
          ),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({
    required this.amount,
    required this.ink,
    required this.words,
    required this.held,
  });

  final String amount;
  final Color ink;
  final String words;
  final bool held;

  /// [child] as it will be, or, [held], a block of [style] in its place.
  Widget _part(Widget child, TextStyle style, double widthFactor) {
    if (!held) return child;
    return HeldPlace(
      over: Align(
        alignment: AlignmentDirectional.topStart,
        child: SkeletonText(style: style, widthFactor: widthFactor),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space4,
        vertical: AppSpacing.space3,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: Semantics(
        container: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _part(
              TickIn(
                value: amount,
                child: OneWordFits(
                  amount,
                  style: AppTextStyles.title2.copyWith(color: ink),
                ),
              ),
              AppTextStyles.title2,
              ComponentAmounts.skeletonDetailWidths.first,
            ),
            _part(
              WidestWordFits(
                child: Text(
                  words,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ),
              AppTextStyles.footnote,
              ComponentAmounts.skeletonTitleWidths.first,
            ),
          ],
        ),
      ),
    );
  }
}
