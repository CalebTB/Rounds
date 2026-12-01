import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'next_birthday.dart';

/// One birthday on the Crew tab's Birthdays strip (MvpCrew): a card with
/// the date tile, the first name in `body-strong` on one line, and how long
/// until it in `footnote` and `text-muted` ("in 19 days", "Tomorrow",
/// "Today").
///
/// The tile is the birthday's `sunny-tint` while it is among the next ones
/// ([soonest]) and `bg` after, as the board draws the first card against
/// the other two. Never the year.
///
/// With [onOpen] the card opens the member's profile; your own card has
/// none (Your profile is Sprint 11). A screen reader hears the card as one
/// line: "Priya's birthday, Dec 15, in 19 days".
class CrewBirthdayCard extends StatelessWidget {
  const CrewBirthdayCard({
    super.key,
    required this.birthday,
    required this.today,
    required this.isYou,
    required this.soonest,
    this.onOpen,
  });

  final UpcomingBirthday birthday;

  /// Today on this phone's calendar, for the tile's label.
  final CalendarDay today;

  /// Whether it is your own: "You", as on your member row.
  final bool isYou;

  /// Whether it is the next birthday to come, or on the same day as it.
  final bool soonest;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final next = birthday.next;
    final name = isYou ? strings.crewYou : birthday.member.firstName;
    final countdown = strings.birthdayCountdown(next.daysAway);
    final date = next.day.toDateTime();
    final label = isYou
        ? strings.crewBirthdayYoursLabel(date, countdown)
        : strings.crewBirthdayCountdownLabel(name, date, countdown);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      spacing: AppSpacing.space2,
      children: [
        DateTile(
          day: next.day,
          today: today,
          state: soonest ? DateTileState.birthday : DateTileState.answered,
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            OneLineText(
              name,
              style: AppTextStyles.bodyStrong.copyWith(color: c.text),
            ),
            // "Tomorrow" is held unseen under it, so the strip lays out the
            // same way whatever the day: three across while that widest
            // countdown word fits, as its skeleton does.
            Stack(
              children: [
                HeldPlace(
                  child: Text(
                    strings.birthdayCountdown(1),
                    style: AppTextStyles.footnote,
                  ),
                ),
                Text(
                  countdown,
                  style: AppTextStyles.footnote.copyWith(color: c.textMuted),
                ),
              ],
            ),
          ],
        ),
      ],
    );
    final card = AppCard(
      onTap: onOpen,
      semanticLabel: label,
      child: ExcludeSemantics(
        child: Align(alignment: AlignmentDirectional.topStart, child: body),
      ),
    );
    if (onOpen != null) return card;
    return Semantics(container: true, label: label, child: card);
  }
}
