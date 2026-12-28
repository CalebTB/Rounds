import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../money/cost_kind.dart';
import '../money/cost_mark.dart';
import 'activity_chip.dart';
import 'activity_end.dart';

/// One cost in Activity (MvpMoney): the money icon on a `bg` tile, what it
/// was for in `body-strong` (one line, then "…", as a row's title is),
/// its event and whole amount in `footnote` and `text-muted`
/// ("Friendsgiving · $96", wrapping in full at large text sizes, so the
/// amount is never cut), and the chip that says where you
/// stand with it (`ActivityEnd`). A Rounds+ pass's cost has the Rounds
/// mark and its group in their places (`CostMark`, V2PlusMoney). `space-2` by `space-4` padding, `space-3`
/// between its parts, at least `row-min` tall, with the group's hairline
/// above it.
///
/// The whole row opens the cost's Expense screen. As the board draws it,
/// it has no chevron. When the chip would crowd the words, at the largest
/// text on a small phone, it goes under them (`TextAndEnd`).
class ActivityRow extends StatelessWidget {
  const ActivityRow({
    super.key,
    this.kind = CostKind.event,
    required this.note,
    required this.detail,
    required this.end,
    required this.onOpen,
  });

  /// Which mark it starts with.
  final CostKind kind;

  /// What the cost was for: "Groceries", or "Rounds+" for a pass's.
  final String note;

  /// "Friendsgiving · $96", or for a pass's, "The Usuals · $24.99".
  final String detail;
  final ActivityEnd end;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Someone's words, up to 60 characters: one line, then "…"
        // (ListRow README); a word too wide for its line shrinks rather
        // than break (`OneLineText`).
        OneLineText(
          note,
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        // The event and the amount wrap in full at large text sizes, so
        // the amount is never cut; an event's name too wide for its line
        // shrinks rather than break.
        OneWordFits(
          detail,
          style: AppTextStyles.footnote.copyWith(color: c.textMuted),
        ),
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
            CostMark(kind),
            Expanded(
              child: TextAndEnd(
                text: words,
                end: ActivityChip(end: end),
              ),
            ),
          ],
        ),
      ),
    );
    return Pressable(
      onTap: onOpen,
      child: RowHairline(hasLeading: true, child: row),
    );
  }
}
