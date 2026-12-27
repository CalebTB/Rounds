import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/config/limits_providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'answers_cells.dart';
import 'answers_name.dart';
import 'answers_grid_row.dart';
import 'answers_sliding_grid.dart';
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
///
/// A poll with more days than a free group's can have (`app_config`'s
/// `poll_max_days`, five) slides instead (V2DaysTenGrid, V2DaysTenGridEnd;
/// limits-1, Builds 5): its day columns are as wide as five days' would
/// be, the names keep the room five days leave them and stay put, and the
/// days slide sideways under a finger, stopping on a whole day
/// (`AnswersSlide`). The days run to the card's end edge and fade out
/// over the last column's width wherever more of them wait that way. At
/// the larger text sizes the columns grow with the text, and the names
/// take up to half the card, without their faces once they no longer fit
/// beside one, under "7 PM" and over "Can" (V2DaysTenGridLarge).
class AnswersGrid extends ConsumerWidget {
  const AnswersGrid({
    super.key,
    required this.table,
    required this.timeLine,
    required this.today,
    required this.zone,
    this.timeAlone,
  });

  final AnswersTable table;

  /// "All 7 PM" above the names, or null for a poll with no time.
  final String? timeLine;

  /// "7 PM", for where the names have little room, or null as [timeLine].
  final String? timeAlone;
  final CalendarDay today;
  final PhoneTimeZone zone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = table.days;
    // The most days that fit without sliding: a free group's most.
    final fits = ref.watch(pollLimitsProvider).value?.maxDays;
    if (fits != null && fits > 0 && days.length > fits) {
      return SlidingAnswersGrid(grid: this, fits: fits);
    }
    final c = context.colors;
    final strings = AppLocalizations.of(context);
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
            }) => AnswersGridRow(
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
                  dayTiles(strings),
                  line: false,
                  head: true,
                ),
                for (final (i, person) in table.people.indexed)
                  row(
                    AnswersName(person: person, scaler: names),
                    marks(person),
                    line: i > 0,
                  ),
                row(
                  WidestWordFits(
                    child: Text(
                      strings.pollAnswersTotal,
                      style: AppTextStyles.calloutStrong.copyWith(
                        color: c.text,
                      ),
                    ),
                  ),
                  totals(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  /// The days across the top, each as a tile.
  List<Widget> dayTiles(AppLocalizations strings) => [
    for (final day in table.days)
      AnswersDayTile(
        day: day.start.dayIn(zone),
        today: today,
        best: table.best.contains(day.id),
        spoken: _spoken(strings, day.start.dayIn(zone), day.id),
      ),
  ];

  /// [person]'s answer to each day.
  List<Widget> marks(AnswersPerson person) => [
    for (final day in table.days)
      AnswerMark(vote: table.voteOf(person.member.id, day)),
  ];

  /// How many can make each day.
  List<Widget> totals() => [
    for (final day in table.days)
      AnswersTotal(
        count: table.totals[day.id] ?? 0,
        best: table.best.contains(day.id),
      ),
  ];

  String _spoken(AppLocalizations strings, CalendarDay day, String id) {
    final date = strings.pollAnswersDaySpoken(day.toDateTime());
    return table.best.contains(id) ? strings.pollAnswersBestSpoken(date) : date;
  }
}
