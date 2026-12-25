import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../layout/one_word_fits.dart';
import '../layout/tap_slop.dart';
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
/// With [onTap] the row opens the balance, and its action, Pay or Nudge,
/// stays a target of its own (Caleb, Dec 24; the ListRow README leaves a
/// row with a button untappable). It has no chevron either way: the action
/// is at its end.
///
/// When the amount and the action would crowd the words, at the largest
/// text on a small phone, they go under them (`TextAndEnd`), and the action
/// goes under the amount once the two don't fit side by side; an amount
/// wider than the whole line shrinks to fit rather than break
/// (`OneWordFits`). Up to the largest ordinary text size they may take two
/// thirds of the row before they do, so a Nudge that grows to "Nudged"
/// stays where it is, and a title it leaves less room wraps rather than
/// lose its end. At the accessibility sizes it is a half, and one line.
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
    this.subtitle,
    this.action,
    this.semanticLabel,
    this.onTap,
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

  final String? semanticLabel;

  /// Opens the balance; null while it can't, as offline.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final sub = subtitle;
    final heard = semanticLabel == null;
    final size = AppTextStyles.bodyStrong.fontSize!;
    final ordinary =
        MediaQuery.textScalerOf(context).scale(size) <=
        size * ComponentAmounts.ordinaryTextMaxScale;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // A name one word too wide for its line shrinks rather than
        // break.
        OneWordFits(
          title,
          maxLines: ordinary ? 3 : 1,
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
        if (act != null) TapSlop(child: act),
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
                endMaxShare: ordinary
                    ? ComponentAmounts.balanceEndMaxShare
                    : ComponentAmounts.rowEndMaxShare,
              ),
            ),
          ],
        ),
      ),
    );
    final lined = RowHairline(hasLeading: true, child: row);
    if (onTap != null) {
      // A tap on the action goes to it alone, never to the row under it:
      // not its press, nor a second tap while a nudge is on its way.
      return TapSlopScope(
        child: Pressable(
          onTap: onTap,
          semanticLabel: semanticLabel,
          child: lined,
        ),
      );
    }
    return Semantics(container: true, label: semanticLabel, child: lined);
  }
}
