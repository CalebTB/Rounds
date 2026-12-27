import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/motion/moves_along.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'add_day_tile.dart';
import 'offered_day_arrives.dart';
import 'offered_day_tile.dart';

/// Start a poll's "Days to offer" (MvpPollNew, MvpPollNewEmpty): the
/// heading in `overline`, capitals, `text-muted`, `space-2` over a card on
/// `surface` with the `outline` edge and `radius-md` corners, holding the
/// days offered, earliest first, each with its remove badge, then the Add
/// tile while another day can be offered ([onAdd] non-null).
///
/// The pieces wrap onto more lines as the phone narrows, the text grows
/// or a Rounds+ group offers more than a row holds: ten days are two rows
/// of five on a 390-point phone (V2DaysTen; limits-1, Builds 5), `space-3`
/// apart. Each keeps its badge's room above and at its end
/// ([offeredDayRoom]), so the card's padding, `space-4` all round and
/// `space-3` at the bottom on the board, is that much less at the top and
/// end, the pieces have no gap of their own across, and a second row
/// needs only `space-1` more above it.
///
/// A new day pops into its place and the Add tile moves along, onto a
/// second row when the first is full, the card growing with it; at the
/// most days the Add tile fades out under the day that takes its place
/// (Motion 75 · Up to 10 days; `OfferedDayArrives`, `MovesAlong`). With
/// Reduce Motion on every change crossfades in place.
class OfferedDays extends StatefulWidget {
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
  State<OfferedDays> createState() => _OfferedDaysState();
}

class _OfferedDaysState extends State<OfferedDays> {
  /// The days and whether the Add tile showed at the last build: a day
  /// not among them is new. Null before the first build, when none is.
  Set<CalendarDay>? _shown;
  bool _hadAdd = false;

  static void _nothing() {}

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = widget.days;
    final add = widget.onAdd;
    final before = _shown;
    bool fresh(CalendarDay day) => before != null && !before.contains(day);
    // The Add tile went as a day came: it fades out in the last place.
    final addWent = _hadAdd && add == null && days.any(fresh);
    _shown = days.toSet();
    _hadAdd = add != null;
    final grows = ReduceMotion.plan(
      context,
      duration: AppDurations.durationBase,
      curve: AppEasing.easeSettle,
    );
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
          key: widget.cardKey,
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
            child: AnimatedSize(
              // With Reduce Motion on it has its new size at once.
              duration: grows.duration,
              curve: grows.moves ? grows.curve : const Threshold(0),
              alignment: AlignmentDirectional.topStart,
              clipBehavior: Clip.none,
              child: Wrap(
                runSpacing: AppSpacing.space1,
                children: [
                  for (final day in days)
                    OfferedDayArrives(
                      key: ValueKey(day),
                      fresh: fresh(day),
                      leaving: addWent && day == days.last
                          ? const AddDayTile(onTap: _nothing)
                          : null,
                      child: OfferedDayTile(
                        day: day,
                        onRemove: () => widget.onRemove(day),
                      ),
                    ),
                  if (add != null)
                    MovesAlong(
                      // The same tile wherever it is in the strip.
                      key: const ValueKey(AddDayTile),
                      child: AddDayTile(key: widget.addKey, onTap: add),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
