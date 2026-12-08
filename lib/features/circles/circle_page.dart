import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../events/event_summary.dart';
import 'circle.dart';
import 'circle_coming_up.dart';
import 'circle_member_tile.dart';
import 'circle_overline.dart';
import 'circle_people.dart';

/// A circle once it has loaded (V2Circle): its name in `title-1`, the line
/// that says whose group it is in and who can see it, "In this circle · 4"
/// with everyone in it two per row, you first and "Started it" under
/// whoever started it, then "Coming up" and its events. "New event for
/// Climbers" is pinned under them (`PinnedActionBody`).
class CirclePage extends StatelessWidget {
  const CirclePage({
    super.key,
    required this.circle,
    required this.group,
    required this.events,
    required this.personId,
    required this.today,
    required this.zone,
    required this.onNewEvent,
  });

  final Circle circle;
  final CrewGroup group;

  /// The circle's own upcoming events, soonest first.
  final List<EventSummary> events;
  final String? personId;
  final CalendarDay today;
  final PhoneTimeZone zone;
  final VoidCallback onNewEvent;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final c = context.colors;
    final people = circlePeople(circle, group, personId);
    return PinnedActionBody(
      margin: AppSpacing.space4,
      actionGap: AppSpacing.space3,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space1,
              AppSpacing.space2,
              AppSpacing.space1,
              AppSpacing.space1,
            ),
            child: Semantics(
              header: true,
              child: WidestWordFits(
                child: Text(
                  circle.name,
                  style: AppTextStyles.title1.copyWith(color: c.text),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
            child: Text(
              strings.circleIntro(circle.memberCount, group.name),
              style: AppTextStyles.footnote.copyWith(color: c.textMuted),
            ),
          ),
          CircleOverline(
            strings.circleMembersHeading(circle.memberCount),
            top: AppSpacing.space4,
          ),
          AppTileGrid(
            semanticLabel: strings.circleMembersLabel,
            tiles: [
              for (final member in people)
                CircleMemberTile(
                  member: member,
                  title: member.id == personId
                      ? strings.crewYou
                      : member.firstName,
                  note: circle.isCreator(member.id)
                      ? strings.circleStartedIt
                      : null,
                ),
            ],
          ),
          CircleOverline(strings.circleComingUp, top: AppSpacing.space5),
          CircleComingUp(
            events: events,
            crew: group,
            personId: personId,
            today: today,
            zone: zone,
          ),
        ],
      ),
      action: AppButton(
        label: strings.circleNewEventFor(circle.name),
        onPressed: onNewEvent,
      ),
    );
  }
}
