import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../poll/poll_words.dart';

/// One day on a date poll's live card (V2ChatCardPoll): its date tile,
/// `space-3` from the weekday in `body-strong` over "4 of 9 can" in
/// `footnote`, then Can and Can't at the row's end with your vote filled
/// plum (Motion 5), `space-2` above and below. Every day but the first
/// has the `border` hairline above it. The count ticks as it changes
/// (Motion 42); at a large text size the choice goes under the words
/// (`TextAndEnd`).
class PollLiveDay extends StatelessWidget {
  const PollLiveDay({
    super.key,
    required this.day,
    required this.today,
    required this.count,
    required this.mine,
    required this.first,
    required this.onVote,
  });

  final CalendarDay day;
  final CalendarDay today;

  /// "4 of 9 can".
  final String count;

  /// Your vote: true Can, false Can't, null not yet.
  final bool? mine;
  final bool first;
  final ValueChanged<bool> onVote;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final words = AppLocalizations.of(context);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        OneWordFits(
          words.pollWeekday(day.toDateTime()),
          style: AppTextStyles.bodyStrong.copyWith(color: c.text),
        ),
        TickIn(
          value: count,
          child: Text(
            count,
            style: AppTextStyles.footnote.copyWith(color: c.textMuted),
          ),
        ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!first) Divider(height: 0, color: c.border),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
          child: Row(
            spacing: AppSpacing.space3,
            children: [
              DateTile(day: day, today: today, state: DateTileState.answered),
              Expanded(
                child: TextAndEnd(
                  text: text,
                  end: AppChoice<bool>(
                    small: true,
                    semanticLabel: words.pollDayName(day),
                    picked: mine,
                    options: [
                      AppChoiceOption(value: true, label: words.pollCan),
                      AppChoiceOption(value: false, label: words.pollCant),
                    ],
                    onPicked: onVote,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
