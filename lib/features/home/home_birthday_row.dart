import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/next_birthday.dart';
import '../events/event_words.dart';

/// The birthday row under Coming up on Home (MvpHome): a reminder card
/// with the date tile in the birthday's `sunny-tint`, "Priya's birthday"
/// ("Your birthday" for your own) in `body-strong`, and "Tuesday · in 19
/// days" in `footnote` and `text-muted`, each on one line, as an event
/// card's are. It has no button and opens nothing (set 2: "a reminder with
/// a countdown and no button"). Never the year.
///
/// The Events tab's Upcoming draws each birthday within the month the same
/// way, among its event cards (`EventsList`, Caleb, Dec 2).
///
/// A screen reader hears the whole day first, as on an event card, since
/// it skips the tile.
class HomeBirthdayRow extends StatelessWidget {
  const HomeBirthdayRow({
    super.key,
    required this.birthday,
    required this.today,
    required this.isYou,
  });

  final UpcomingBirthday birthday;

  /// Today on this phone's calendar.
  final CalendarDay today;

  /// Whether it is your own birthday.
  final bool isYou;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final next = birthday.next;
    final title = isYou
        ? strings.homeBirthdayYours
        : strings.homeBirthdayTitle(birthday.member.firstName);
    final detail = strings.homeBirthdayDetail(
      next.day.toDateTime(),
      strings.birthdayCountdownAfter(next.daysAway),
    );
    return MergeSemantics(
      child: AppCard(
        child: TextAndEnd(
          endLeads: true,
          endMaxShare: null,
          beside: AppSpacing.space3,
          underGap: AppSpacing.space3,
          end: DateTile(
            day: next.day,
            today: today,
            state: DateTileState.birthday,
          ),
          text: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Semantics(label: eventCardDaySpoken(strings, next.day)),
              OneLineText(
                title,
                style: AppTextStyles.bodyStrong.copyWith(color: c.text),
              ),
              OneLineText(
                detail,
                style: AppTextStyles.footnote.copyWith(color: c.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
