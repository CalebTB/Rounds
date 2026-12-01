import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../core/clock/calendar_day.dart';
import '../crew/crew_group.dart';
import '../crew/next_birthday.dart';
import '../events/events_skeleton.dart';
import '../events/held_date_tile.dart';
import 'coming_up.dart';
import 'home_birthday_row.dart';
import 'home_rsvp_choices.dart';

/// Coming up on its way, under the Up next card's skeleton
/// (MvpHomeLoading's second and third blocks): the heading as a block,
/// held with its See all at their real size, then a card's shape for
/// each of the [comingUpShown] events that can land, as the Events tab's
/// skeleton draws them (`EventCardSkeletonBody`), then the birthday row's
/// (`HomeBirthdayRow`), as the board draws a third row. The birthday may
/// land among the events rather than under them: the rows are as tall.
///
/// Each holds the room of the choices of a card still waiting on your
/// answer, drawn empty: an answered one lands shorter. It shows nothing for its first 300 ms; screen readers skip it, as the
/// Up next skeleton says "Loading your plans" once for both.
class ComingUpSkeleton extends StatelessWidget {
  const ComingUpSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return QuietStart(
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppSectionHeading.skeleton(
              strings.homeComingUp,
              linkLabel: strings.homeSeeAll,
            ),
            for (var i = 0; i < comingUpShown; i++)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.space2),
                child: AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      EventCardSkeletonBody(index: i),
                      // A card still waiting on your answer has its
                      // choices: their room is held, nothing drawn.
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.space3),
                        child: HeldPlace(
                          child: HomeRsvpChoices(
                            picked: null,
                            onPicked: (_) {},
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.space2),
              child: _BirthdaySkeleton(),
            ),
          ],
        ),
      ),
    );
  }
}

/// The birthday row on its way: the card, with the widest date tile and
/// two lines as blocks, held at the size of "Your birthday" with a
/// countdown of three digits.
class _BirthdaySkeleton extends StatelessWidget {
  const _BirthdaySkeleton();

  /// A Wednesday 300 days from a sample today: the longest weekday and a
  /// three-digit countdown. Never shown.
  static final _today = CalendarDay(2000, DateTime.march, 2);
  static final _sample = (
    member: CrewMember(
      id: '',
      firstName: '',
      birthMonth: DateTime.december,
      birthDay: 27,
      role: CrewRole.member,
      joinedAt: DateTime.utc(2000),
      joinOrder: 0,
    ),
    next: NextBirthday(
      day: CalendarDay(2000, DateTime.december, 27),
      daysAway: 300,
    ),
  );

  @override
  Widget build(BuildContext context) {
    const titles = ComponentAmounts.skeletonTitleWidths;
    const details = ComponentAmounts.skeletonDetailWidths;
    return HeldPlace(
      over: AppCard(
        child: Row(
          spacing: AppSpacing.space3,
          children: [
            const HeldDateTile(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SkeletonText(
                    style: AppTextStyles.bodyStrong,
                    widthFactor: titles.last,
                  ),
                  SkeletonText(
                    style: AppTextStyles.footnote,
                    widthFactor: details.last,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      child: HomeBirthdayRow(birthday: _sample, today: _today, isYou: true),
    );
  }
}
