import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import 'add_day_tile.dart';
import 'offered_day_tile.dart';

/// Start a poll's "Days to offer" (MvpPollNew, MvpPollNewEmpty): the
/// heading in `overline`, capitals, `text-muted`, `space-2` over a card on
/// `surface` with the `outline` edge and `radius-md` corners, holding the
/// days offered, earliest first, each with its remove badge, then the Add
/// tile while another day can be offered ([onAdd] non-null).
///
/// The pieces wrap onto more lines as the phone narrows or the text
/// grows. Each keeps its badge's room above and at its end
/// ([offeredDayRoom]), so the card's padding, `space-4` all round and
/// `space-3` at the bottom on the board, is that much less at the top and
/// end, and the pieces have no gap of their own.
class OfferedDays extends StatelessWidget {
  const OfferedDays({
    super.key,
    required this.days,
    required this.onRemove,
    required this.onAdd,
    this.cardKey,
    this.addKey,
  });

  final List<CalendarDay> days;
  final ValueChanged<CalendarDay> onRemove;

  /// Null at the most days: the Add tile goes.
  final VoidCallback? onAdd;

  /// On the card, which the iPhone wheel keeps above itself, and on the
  /// Add tile, which it opens from.
  final Key? cardKey;
  final Key? addKey;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final add = onAdd;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
          child: Semantics(
            header: true,
            child: Text(
              AppLocalizations.of(context).pollFormDaysHeading.toUpperCase(),
              style: AppTextStyles.overline.copyWith(color: c.textMuted),
            ),
          ),
        ),
        DecoratedBox(
          key: cardKey,
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.radiusMd),
            border: Border.all(color: c.outline),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.space4,
              AppSpacing.space4 - AppSpacing.space2,
              AppSpacing.space4 - AppSpacing.space2,
              AppSpacing.space3,
            ),
            child: Wrap(
              children: [
                for (final day in days)
                  OfferedDayTile(
                    key: ValueKey(day),
                    day: day,
                    onRemove: () => onRemove(day),
                  ),
                if (add != null) AddDayTile(key: addKey, onTap: add),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
