import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';

/// One day of a poll in its list group (MvpPoll, MvpPollHost): the date
/// tile, `space-3` from the weekday in `body-strong` over its count line
/// in `footnote`, then [end], Can and Can't or Pick, at the row's end,
/// `space-2` by `space-3` in. Every row but the first has the `border`
/// hairline above it, across the whole row, as the boards draw it.
///
/// Once [end] would crowd the words, at a large text size on a small
/// phone, it goes under them (`TextAndEnd`). When the count changes, as it
/// does when you vote, it ticks (Motion 5, "counts tick"; `TickIn`).
class PollDayRow extends StatelessWidget {
  const PollDayRow({
    super.key,
    required this.day,
    required this.today,
    required this.tone,
    required this.count,
    this.countInk,
    this.end,
  });

  /// The day on this phone's calendar.
  final CalendarDay day;
  final CalendarDay today;
  final DateTileState tone;

  /// "4 of 8 can".
  final String count;

  /// The count's colour: `text-muted` unless given.
  final Color? countInk;
  final Widget? end;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // "Wednesday" at the largest text on a small phone shrinks to fit
        // rather than break (Sprint 3, `OneWordFits`).
        OneWordFits(
          strings.pollWeekday(day.toDateTime()),
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        TickIn(
          value: count,
          child: Text(
            count,
            style: AppTextStyles.footnote.copyWith(
              color: countInk ?? c.textMuted,
            ),
          ),
        ),
      ],
    );
    final trailing = end;
    final line = RowHairline.lineFor(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ?line,
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space3,
            vertical: AppSpacing.space2,
          ),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              DateTile(day: day, today: today, state: tone),
              Expanded(
                child: trailing == null
                    ? words
                    : TextAndEnd(text: words, end: trailing),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
