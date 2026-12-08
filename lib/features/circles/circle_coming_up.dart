import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../events/event_card.dart';
import '../events/event_card_opener.dart';
import '../events/event_summary.dart';
import '../events/event_words.dart';
import '../events/going_members.dart';

/// A circle's upcoming events (V2Circle, "Coming up"): the Events tab's
/// cards (`EventCard`), soonest first, `space-2` apart. Each grows into its
/// event's page inside the Crew tab (Motion 14, `EventCardOpener`).
///
/// With none, a quiet line says nothing is planned yet; the board doesn't
/// draw that state.
class CircleComingUp extends StatelessWidget {
  const CircleComingUp({
    super.key,
    required this.events,
    required this.crew,
    required this.personId,
    required this.today,
    required this.zone,
  });

  /// The circle's own upcoming events, in the order they happen.
  final List<EventSummary> events;
  final CrewGroup crew;
  final String? personId;
  final CalendarDay today;
  final PhoneTimeZone zone;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (events.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space1),
        child: Text(
          strings.circleNothingComingUp,
          style: AppTextStyles.footnote.copyWith(
            color: context.colors.textMuted,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space2,
      children: [
        for (final summary in events)
          EventCardOpener(
            tabRoot: AppRoutes.crew,
            eventId: summary.event.id,
            card: (context, open) => EventCard(
              summary: summary,
              today: today,
              zone: zone,
              going: goingHeadcount(summary, crew),
              upNext: false,
              cancelledLine: summary.event.isCancelled
                  ? eventCancelledLine(
                      strings,
                      summary.event,
                      crew: crew,
                      personId: personId,
                    )
                  : null,
              onOpen: open,
            ),
          ),
      ],
    );
  }
}
