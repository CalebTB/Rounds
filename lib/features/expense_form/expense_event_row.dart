import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'expense_event_choice.dart';

/// One event in the Which event? sheet (MvpExpenseEvent): an outlined tile
/// on `bg`, at least `row-min` tall, its date tile, its title in
/// `body-strong` over [line] in `footnote` and `text-muted`, and at the end
/// a `space-6` circle: `plum` with a tick for the event picked, an empty
/// one with the 2px `fill` ring for the others.
///
/// The tiles stack `space-1` apart with `radius-md` on the outside of the
/// stack and `radius-xs` where two meet ([first], [last]), as the sheet's
/// action tiles do. A screen reader hears it as one of a radio group.
class ExpenseEventRow extends StatelessWidget {
  const ExpenseEventRow({
    super.key,
    required this.choice,
    required this.line,
    required this.today,
    required this.picked,
    required this.first,
    required this.last,
    required this.onTap,
  });

  final ExpenseEventChoice choice;
  final String line;
  final CalendarDay today;
  final bool picked;
  final bool first;
  final bool last;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const outer = Radius.circular(AppRadii.radiusMd);
    const inner = Radius.circular(AppRadii.radiusXs);
    final radius = BorderRadius.vertical(
      top: first ? outer : inner,
      bottom: last ? outer : inner,
    );
    final day = choice.day;
    return Pressable(
      onTap: onTap,
      selected: picked,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.bg,
          borderRadius: radius,
          border: Border.all(color: c.outline),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSizes.rowMin),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space3,
              vertical: AppSpacing.space2,
            ),
            child: Row(
              spacing: AppSpacing.space3,
              children: [
                if (day != null)
                  DateTile(day: day, today: today, state: DateTileState.raised),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      WidestWordFits(
                        child: Text(
                          choice.title,
                          style: AppTextStyles.bodyStrong.copyWith(
                            color: c.text,
                          ),
                        ),
                      ),
                      WidestWordFits(
                        child: Text(
                          line,
                          style: AppTextStyles.footnote.copyWith(
                            color: c.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _PickCircle(picked: picked),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The circle at a row's end: `plum` with an `on-plum` tick when picked,
/// `surface` with the 2px `fill` ring when not.
class _PickCircle extends StatelessWidget {
  const _PickCircle({required this.picked});

  final bool picked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final circle = SizedBox.fromSize(
      size: const Size.square(AppSpacing.space6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: picked ? c.plum : c.surface,
          border: picked
              ? null
              : Border.all(color: c.fill, width: Hairlines.ring),
        ),
        child: picked
            ? Center(
                child: AppIcon(
                  AppIcons.check,
                  size: ComponentAmounts.choiceTickIcon,
                  color: c.onPlum,
                ),
              )
            : null,
      ),
    );
    if (!picked) return ExcludeSemantics(child: circle);
    return Semantics(
      label: AppLocalizations.of(context).expenseFormEventPicked,
      child: ExcludeSemantics(child: circle),
    );
  }
}
