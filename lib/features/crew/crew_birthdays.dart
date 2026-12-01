import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import 'crew_birthday_card.dart';
import 'crew_group.dart';
import 'next_birthday.dart';

/// "Birthdays" on the Crew tab (MvpCrew): the `title-2` heading, then the
/// next three birthdays among everyone, you included, soonest first and
/// two on one day by name (`upcomingBirthdays`), as three cards side by
/// side, `space-2` apart. Once a card's widest word no longer fits a third
/// of the width, at large text sizes, each card takes a row of its own
/// (`AppTileGrid`).
///
/// A friend's card opens their profile ([onOpenMember]); yours opens
/// nothing yet (Your profile is Sprint 11). The Crew tab leaves the strip
/// out while it's just you.
class CrewBirthdays extends StatelessWidget {
  const CrewBirthdays({
    super.key,
    required this.group,
    required this.personId,
    required this.today,
    required this.onOpenMember,
  });

  /// How many birthdays the strip shows (MvpCrew; set 6's "the next three
  /// birthdays").
  static const shown = 3;

  final CrewGroup group;

  /// Who is signed in: their card says "You".
  final String? personId;

  /// Today on this phone's calendar: each phone counts down on its own.
  final CalendarDay today;
  final ValueChanged<String> onOpenMember;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final next = upcomingBirthdays(group.members, today: today, count: shown);
    final soonest = next.isEmpty ? null : next.first.next.daysAway;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeading(strings.birthdaysHeading),
        AppTileGrid(
          columns: shown,
          tiles: [
            for (final birthday in next)
              CrewBirthdayCard(
                key: ValueKey(birthday.member.id),
                birthday: birthday,
                today: today,
                isYou: birthday.member.id == personId,
                soonest: birthday.next.daysAway == soonest,
                onOpen: birthday.member.id == personId
                    ? null
                    : () => onOpenMember(birthday.member.id),
              ),
          ],
        ),
      ],
    );
  }
}
