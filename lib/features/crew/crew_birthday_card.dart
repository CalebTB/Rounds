import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../birthday/birthday_models.dart';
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
/// With [onOpen] the tile opens the member's profile, or their birthday
/// plan; your own tile has none. A screen reader hears the tile as one
/// line: "Priya's birthday, Dec 15, in 19 days".
///
/// With an open birthday [plan] (V2BdayCrew, bday-1), the gift mark
/// follows the date in its colour, `crewGiftMark` points, and until you
/// have signed the last line reads "Sign the card" in `label` and
/// `coral-ink`; once you have, the countdown again (Decided 8). The screen
/// reader hears "… Birthday plan open. You haven't signed the card."
/// Your own tile never has one.
class CrewBirthdayCard extends StatelessWidget {
  const CrewBirthdayCard({
    super.key,
    required this.birthday,
    required this.today,
    required this.isYou,
    required this.soonest,
    this.onOpen,
    this.plan,
  });

  final UpcomingBirthday birthday;

  /// Today on this phone's calendar.
  final CalendarDay today;

  /// Whether it is your own: "You", as on your member row.
  final bool isYou;

  /// Whether it is the next birthday to come, or on the same day as it.
  final bool soonest;
  final VoidCallback? onOpen;

  /// Their open birthday plan, or null.
  final BirthdayPlan? plan;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = AppLocalizations.of(context);
    final next = birthday.next;
    final member = birthday.member;
    final name = isYou ? strings.crewYou : member.firstName;
    final countdown = strings.birthdayCountdown(next.daysAway);
    final date = next.day.toDateTime();
    final plan = this.plan;
    final toSign = plan != null && !plan.youSigned;
    final tileLabel = isYou
        ? strings.crewBirthdayYoursLabel(date, countdown)
        : strings.crewBirthdayCountdownLabel(name, date, countdown);
    final label = plan == null
        ? tileLabel
        : toSign
        ? strings.birthdayCrewPlanUnsignedLabel(tileLabel)
        : strings.birthdayCrewPlanLabel(tileLabel);
    final dateInk = soonest ? c.sunnyInk : c.textMuted;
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
                child: Row(
                  spacing: AppSpacing.space1,
                  children: [
                    Flexible(
                      child: OneLineText(
                        strings.crewBirthdayDate(date),
                        style: AppTextStyles.captionStrong.copyWith(
                          color: dateInk,
                        ),
                      ),
                    ),
                    if (plan != null)
                      AppIcon(
                        AppIcons.gift,
                        size: BirthdayPlanAmounts.crewGiftMark,
                        color: dateInk,
                      ),
                  ],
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
            if (toSign)
              Text(
                strings.birthdaySignCard,
                style: AppTextStyles.label.copyWith(color: c.coralInk),
              )
            else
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
