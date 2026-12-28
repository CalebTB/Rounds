import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'event_card_opener.dart';
import 'event_section_label.dart';
import 'event_sections.dart';
import 'event_summary.dart';
import 'event_words.dart';
import 'going_members.dart';
import 'past_event_card.dart';

/// The Events tab's Past view once it has loaded (MvpEventsPast): under
/// each month, newest first, a card for each past event, `space-2` apart
/// (`pastSections`). A month of an earlier year carries its year, as
/// under Upcoming (`EventSectionLabel`).
///
/// Each card grows into its event's page (Motion 14, `EventCardOpener`),
/// which shows a past event as MvpEventPast draws it. The list is the
/// `pastEventsShown` that ended last, so it is built whole, as Upcoming is.
class PastEventsList extends StatelessWidget {
  const PastEventsList({
    super.key,
    required this.events,
    required this.crew,
    required this.today,
    required this.zone,
    required this.personId,
    this.photoCounts = const {},
    this.controller,
  });

  /// Not empty, newest first (`pastEventsProvider`).
  final List<EventSummary> events;

  /// The group, for who went and who cancelled.
  final CrewGroup crew;
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// Who is signed in, for "Cancelled by you".
  final String? personId;

  /// How many photos each event has (`eventPhotoCountsProvider`).
  final Map<String, int> photoCounts;

  /// The tab's scroll position, so tapping Events again goes to the top.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final items = <Widget Function()>[
      for (final section in pastSections(events, zone: zone)) ...[
        () => EventSectionLabel.of(
          key: ValueKey(section.month),
          strings,
          month: section.month,
          today: today,
        ),
        for (final (i, summary) in section.events.indexed)
          () => Padding(
            key: ValueKey(summary.event.id),
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.space2),
            child: EventCardOpener(
              tabRoot: AppRoutes.events,
              eventId: summary.event.id,
              card: (context, open) => PastEventCard(
                summary: summary,
                today: today,
                zone: zone,
                went: goingHeadcount(summary, crew),
                photos: photoCounts[summary.event.id] ?? 0,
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
          ),
      ],
    ];
    return CustomScrollView(
      controller: controller,
      slivers: [
        SliverToBoxAdapter(
          child: ContentMargins(
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.space6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [for (final item in items) item()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
