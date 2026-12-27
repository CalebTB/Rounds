import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'expense_event_choice.dart';

/// One event in the Which event? sheet (MvpExpenseEvent), as a row of the
/// sheet's bordered list (`AppMenuRow`; Menus piece 1): its date tile on
/// the `bg` ground it has on the Events tab, its title in `body-strong`
/// over [line] in `footnote` and `text-muted`, and at the end a `space-6`
/// circle: `plum` with a tick for the event picked, an empty one with the
/// 2px `fill` ring for the others.
///
/// A screen reader hears it as one of a radio group. A word wider than
/// the room shrinks its line whole to fit, so no word breaks inside itself.
class ExpenseEventRow extends StatelessWidget {
  const ExpenseEventRow({
    super.key,
    required this.choice,
    required this.line,
    required this.today,
    required this.picked,
    required this.onTap,
  });

  final ExpenseEventChoice choice;
  final String line;
  final CalendarDay today;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final day = choice.day;
    return AppMenuRow(
      // The date tile is taller than a row's words, so it keeps the
      // `space-2` above and below that the words have.
      mark: day == null
          ? null
          : Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
              child: DateTile(
                day: day,
                today: today,
                state: DateTileState.answered,
              ),
            ),
      title: choice.title,
      detail: line,
      // A long word shrinks whole rather than break inside itself.
      wordsFit: true,
      onTap: onTap,
      selected: picked,
      end: _PickCircle(picked: picked),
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
