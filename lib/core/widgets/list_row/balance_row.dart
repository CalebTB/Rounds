import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/one_word_fits.dart';
import '../layout/text_and_end.dart';
import '../motion/pressable.dart';
import '../motion/tick_in.dart';
import 'row_hairline.dart';

/// One balance with one person, in a list group (MvpMoney's You owe and
/// Owed to you; Home's Balances and a member's "Between you two" reuse
/// it): their face at `avatar-sm`, their name in `body-strong`, what it is
/// for in `footnote` and `text-muted`, the amount in `body-strong`, and an
/// action at the end, such as Pay or Nudge. `space-2` by `space-4`
/// padding, `space-3` between its parts, at least `row-min` tall, with the
/// group's hairline above it (ListRow README).
///
/// The amount is `mint-ink` when it is owed to you ([owedToYou]) and
/// `text` when you owe it (ListRow README, Trailing). When it changes it
/// rolls to the new one (Motion 11 · Amount stepper, `TickIn`).
///
/// The whole row is the target and opens the balance ([onTap]); its
/// action is a target of its own. As the boards draw it, and as the bell's
/// rows are, it has no chevron. When the amount and the action would crowd
/// the words, at the largest text on a small phone, they go under them
/// (`TextAndEnd`), and the action goes under the amount once the two
/// don't fit side by side; an amount wider than the whole line shrinks to
/// fit rather than break (`OneWordFits`).
///
/// Every word on it is passed in, so each screen says it its own way:
/// "Cabin weekend" on the Money tab, "You owe Jordan" on Home.
/// [semanticLabel], when given, is what a screen reader hears for the row
/// in place of its words and amount ("You owe Jordan $18"); the action is
/// still heard on its own.
class BalanceRow extends StatelessWidget {
  const BalanceRow({
    super.key,
    required this.leading,
    required this.title,
    required this.amount,
    required this.owedToYou,
    required this.onTap,
    this.subtitle,
    this.action,
    this.semanticLabel,
  });

  /// The person's face: an `AppAvatar` at `avatar-sm`.
  final Widget leading;
  final String title;

  /// One `footnote` line in `text-muted`; it may wrap to two.
  final String? subtitle;

  /// The amount as written: "$18".
  final String amount;

  /// True for money owed to you, false for money you owe.
  final bool owedToYou;

  /// The small button at the end: Pay, or a Nudge.
  final Widget? action;

  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sub = subtitle;
    final heard = semanticLabel == null;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // A name one word too wide for its line shrinks rather than
        // break; a longer title ends in "…".
        OneWordFits(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        if (sub != null)
          OneWordFits(
            sub,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
      ],
    );
    final figure = TickIn(
      value: amount,
      child: OneWordFits(
        amount,
        style: AppTextStyles.bodyStrong.copyWith(
          color: owedToYou ? c.mintInk : c.text,
        ),
      ),
    );
    final act = action;
    // Side by side as the boards draw them; once the two don't fit the
    // room, as under the words at the largest text on a small phone, the
    // action goes under the amount.
    final end = OverflowBar(
      spacing: AppSpacing.space3,
      overflowSpacing: AppSpacing.space1,
      children: [
        ExcludeSemantics(excluding: !heard, child: figure),
        ?act,
      ],
    );
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space2,
        ),
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            ExcludeSemantics(child: leading),
            Expanded(
              child: TextAndEnd(
                text: ExcludeSemantics(excluding: !heard, child: words),
                end: end,
              ),
            ),
          ],
        ),
      ),
    );
    return Pressable(
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: RowHairline(hasLeading: true, child: row),
    );
  }
}
