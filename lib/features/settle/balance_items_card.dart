import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../money/balance.dart';
import '../money/cost_kind.dart';
import '../money/cost_mark.dart';
import '../money/money_words.dart';
import 'settle_words.dart';

/// The unpaid shares between the two, one row each, in one group
/// (MvpSettle, MvpOwed): the money icon on its tile, what the cost was for
/// over "Cabin weekend · $108 split 6 ways", and the share at the end in
/// `body-strong`. A Rounds+ pass's reads "Rounds+ for The Usuals" over
/// "Yearly · $24.99 split 7 ways", after the Rounds mark (V2PlusSettle).
///
/// The note wraps rather than ending in "…".
///
/// With [onOpen] each row opens its cost's Expense screen, as MvpOwed's
/// rows do; the board draws no chevron, so none shows.
class BalanceItemsCard extends StatelessWidget {
  const BalanceItemsCard({
    super.key,
    required this.items,
    required this.groupName,
    this.onOpen,
  });

  final List<BalanceItem> items;

  /// The group a pass's cost is for; null inside a one-off.
  final String? groupName;
  final void Function(BalanceItem item)? onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final open = onOpen;
    return AppListGroup(
      children: [
        for (final item in items)
          _tappable(
            open == null ? null : () => open(item),
            _ItemRow(
              kind: item.kind,
              title: strings.itemTitle(item, groupName),
              subtitle: strings.itemLine(item),
              amount: strings.amount(item.shareCents),
              textColor: c.text,
              mutedColor: c.textMuted,
            ),
          ),
      ],
    );
  }

  static Widget _tappable(VoidCallback? onTap, Widget row) =>
      onTap == null ? row : Pressable(onTap: onTap, child: row);
}

/// One share's row, laid out as `AppListRow` lays out a thing's: the money
/// icon on its tile, the note in `body-strong` over the event line in
/// `footnote`, and the share at the end, under the words once a word of
/// them wouldn't fit beside it (`TextAndEnd`). Unlike a list row's title,
/// the note wraps rather than end in "…", so its words are read whole at
/// the largest text, and a word wider than its line shrinks the note
/// (`WidestWordFits`).
class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.textColor,
    required this.mutedColor,
  });

  final CostKind kind;
  final String title;
  final String subtitle;
  final String amount;
  final Color textColor;
  final Color mutedColor;

  @override
  Widget build(BuildContext context) {
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        WidestWordFits(
          child: Text(
            title,
            style: AppTextStyles.bodyStrong.copyWith(color: textColor),
          ),
        ),
        Text(
          subtitle,
          style: AppTextStyles.footnote.copyWith(color: mutedColor),
        ),
      ],
    );
    return RowHairline(
      hasLeading: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space4,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              CostMark(kind),
              Expanded(
                child: TextAndEnd(
                  text: words,
                  end: Text(
                    amount,
                    style: AppTextStyles.bodyStrong.copyWith(color: textColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
