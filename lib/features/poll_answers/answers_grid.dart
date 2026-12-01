import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'answers_cells.dart';
import 'answers_name.dart';
import 'answers_table.dart';

/// Everyone's answers' grid (MvpPollGrid, MvpPollGridFive): a `surface`
/// card with the `outline` edge, `radius-md`, `space-3` by `space-4`
/// inside. The days across the top over the people down the side, each
/// row at least `tap-min` tall with `space-1` above and below and a
/// `border` hairline above every row but the first person's, then the
/// "Can make it" totals. Columns are `space-2` apart.
///
/// A day column is one `date-tile` wide. It narrows only as far as it
/// must to keep the name column two date tiles wide, worked out from the
/// room the card has (the boards' `min(var(--date-tile), (100% - 2 ×
/// date-tile - n × space-2) / n)`), so five days fit on the smallest phone
/// with no sideways scrolling. A name is one line and ends in "…".
class AnswersGrid extends StatelessWidget {
  const AnswersGrid({
    super.key,
    required this.table,
    required this.timeLine,
    required this.today,
    required this.zone,
  });

  final AnswersTable table;

  /// "All 7 PM" above the names, or null for a poll with no time.
  final String? timeLine;
  final CalendarDay today;
  final PhoneTimeZone zone;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final days = table.days;
    final time = timeLine;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space4,
          vertical: AppSpacing.space3,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final count = math.max(days.length, 1);
            final fit =
                (constraints.maxWidth -
                    AppSizes.dateTile * 2 -
                    AppSpacing.space2 * count) /
                count;
            final column = math.max(0.0, math.min(AppSizes.dateTile, fit));
            // What the day columns leave, less a face and its gap.
            final nameRoom =
                constraints.maxWidth -
                days.length * (column + AppSpacing.space2) -
                AppSizes.avatarXs -
                AppSpacing.space2;
            final names = AnswersName.namesScaler(
              context,
              names: [
                for (final person in table.people)
                  AnswersName.wordsFor(strings, person),
              ],
              room: nameRoom,
            );
            Widget row(
              Widget lead,
              List<Widget> cells, {
              bool line = true,
              bool head = false,
            }) => _GridRow(
              lead: lead,
              cells: cells,
              column: column,
              line: line,
              head: head,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                row(
                  time == null
                      ? const SizedBox.shrink()
                      : WidestWordFits(
                          child: Text(
                            time,
                            style: AppTextStyles.footnote.copyWith(
                              color: c.textMuted,
                            ),
                          ),
                        ),
                  [
                    for (final day in days)
                      AnswersDayTile(
                        day: day.start.dayIn(zone),
                        today: today,
                        best: table.best.contains(day.id),
                        spoken: _spoken(strings, day.start.dayIn(zone), day.id),
                      ),
                  ],
                  line: false,
                  head: true,
                ),
                for (final (i, person) in table.people.indexed)
                  row(AnswersName(person: person, scaler: names), [
                    for (final day in days)
                      AnswerMark(vote: table.voteOf(person.member.id, day)),
                  ], line: i > 0),
                row(
                  WidestWordFits(
                    child: Text(
                      strings.pollAnswersTotal,
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.text,
                      ),
                    ),
                  ),
                  [
                    for (final day in days)
                      AnswersTotal(
                        count: table.totals[day.id] ?? 0,
                        best: table.best.contains(day.id),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _spoken(AppLocalizations strings, CalendarDay day, String id) {
    final date = strings.pollAnswersDaySpoken(day.toDateTime());
    return table.best.contains(id) ? strings.pollAnswersBestSpoken(date) : date;
  }
}

/// One line of the grid: [lead] in the name column, which takes what the
/// day columns leave, then each of [cells] centred in a column [column]
/// wide, `space-2` before it.
///
/// [head] is the days' line: `space-2` under it and no minimum height. The
/// rest are at least `tap-min` tall with `space-1` above and below, and,
/// with [line], the `border` hairline along their top.
class _GridRow extends StatelessWidget {
  const _GridRow({
    required this.lead,
    required this.cells,
    required this.column,
    required this.line,
    required this.head,
  });

  final Widget lead;
  final List<Widget> cells;
  final double column;
  final bool line;
  final bool head;

  @override
  Widget build(BuildContext context) {
    final content = Row(
      children: [
        Expanded(child: lead),
        for (final cell in cells)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: AppSpacing.space2),
            child: SizedBox(
              width: column,
              child: head ? cell : Center(child: cell),
            ),
          ),
      ],
    );
    if (head) {
      return Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.space2),
        child: content,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        border: line
            ? Border(top: BorderSide(color: context.colors.border))
            : null,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSizes.tapMin),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space1),
          // Heard as one line: the name, then each day's answer.
          child: MergeSemantics(child: content),
        ),
      ),
    );
  }
}
