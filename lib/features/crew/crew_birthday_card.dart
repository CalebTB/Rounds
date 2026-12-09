import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_birthday_ground.dart';
import 'next_birthday.dart';

/// One birthday on the Crew tab's Birthdays strip, as MvpCrew's compact
/// tiles draw it (Caleb, Dec 8): the date in `caption-strong` with the
/// person's face at the end of its line, then the first name in
/// `body-strong` on one line, and how long until it in `footnote` and
/// `text-muted` ("in 19 days", "Tomorrow", "Today").
///
/// The next birthday ([soonest]) fills `sunny-tint` with its date in
/// `sunny-ink`; the others sit on `surface` with the `outline` edge, the
/// date in `text-muted` (`CrewBirthdayGround`). Never the year.
///
/// With [onOpen] the tile opens the member's profile; your own tile has
/// none. A screen reader hears the tile as one line: "Priya's birthday,
/// Dec 15, in 19 days".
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

  /// Today on this phone's calendar.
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
    final member = birthday.member;
    final name = isYou ? strings.crewYou : member.firstName;
    final countdown = strings.birthdayCountdown(next.daysAway);
    final date = next.day.toDateTime();
    final label = isYou
        ? strings.crewBirthdayYoursLabel(date, countdown)
        : strings.crewBirthdayCountdownLabel(name, date, countdown);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.space1),
          child: Row(
            spacing: AppSpacing.space1,
            children: [
              Expanded(
                child: OneLineText(
                  strings.crewBirthdayDate(date),
                  style: AppTextStyles.captionStrong.copyWith(
                    color: soonest ? c.sunnyInk : c.textMuted,
                  ),
                ),
              ),
              AppAvatar(
                name: member.firstName,
                color: AvatarColor.forPerson(member.id),
                personId: member.id,
                size: AvatarSize.xs,
              ),
            ],
          ),
        ),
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
    );
    final tile = CrewBirthdayGround(
      soonest: soonest,
      child: ExcludeSemantics(
        child: Align(alignment: AlignmentDirectional.topStart, child: body),
      ),
    );
    if (onOpen != null) {
      return Pressable(onTap: onOpen!, semanticLabel: label, child: tile);
    }
    return Semantics(container: true, label: label, child: tile);
  }
}
