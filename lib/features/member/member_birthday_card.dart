import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/next_birthday.dart';

/// A member's birthday (MvpMember): a card with the date tile of their
/// next birthday on `bg`, `space-3` before "Birthday" in `body-strong` and,
/// under it in `footnote` and `text-muted`, its weekday, date and
/// countdown: "Friday, Jan 22 · in 57 days". A month and a day, never a
/// year or an age (screen build notes, set 6): the next birthday's year
/// only picks the weekday.
///
/// Once a word of the line wouldn't fit beside the tile, as at the
/// largest text on a small phone, the tile goes above the words
/// (`TextAndEnd`), as an event card's does.
class MemberBirthdayCard extends StatelessWidget {
  const MemberBirthdayCard({
    super.key,
    required this.next,
    required this.today,
  });

  /// The next birthday, on this phone's calendar.
  final NextBirthday next;

  /// Today on this phone's calendar (`PhoneToday.day`).
  final CalendarDay today;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final day = next.day.toDateTime();
    final line = strings.memberBirthdayLine(
      day,
      day,
      strings.birthdayCountdownAfter(next.daysAway),
    );
    return AppCard(
      child: MergeSemantics(
        child: TextAndEnd(
          endLeads: true,
          endMaxShare: null,
          beside: AppSpacing.space3,
          underGap: AppSpacing.space3,
          end: DateTile(
            day: next.day,
            today: today,
            state: DateTileState.answered,
          ),
          text: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                strings.memberBirthdayLabel,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
              Text(
                line,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
