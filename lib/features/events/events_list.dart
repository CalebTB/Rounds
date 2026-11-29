import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import 'event_card.dart';
import 'event_card_opener.dart';
import 'event_section_label.dart';
import 'event_sections.dart';
import 'event_summary.dart';
import 'going_members.dart';

/// The Events tab once its events have loaded (MvpEvents): under THIS
/// WEEK, then each month, a card for each upcoming event, `space-2` apart,
/// soonest first. The first card's tile is the screen's one coral tile.
///
/// It scrolls under the pinned title; the screen's `LoadView` lets it be
/// pulled down to refresh (Motion 13). Each card grows into its event's
/// page (Motion 14, `EventCardOpener`). A group's upcoming events are a
/// few dozen at most, so the list is built whole, as Crew's members are,
/// and scrolling to any card lands on it.
class EventsList extends StatelessWidget {
  const EventsList({
    super.key,
    required this.events,
    required this.crew,
    required this.today,
    required this.zone,
    this.controller,
  });

  /// Not empty, in the order they happen (`upcomingEventsProvider`).
  final List<EventSummary> events;

  /// The group, for who is going.
  final CrewGroup crew;
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// The tab's scroll position, so tapping Events again goes to the top.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final index = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final sections = eventSections(
      events,
      today: today,
      zone: zone,
      // Flutter counts from Sunday, 0; a DateTime from Monday, 1.
      firstWeekday: index == 0 ? DateTime.sunday : index,
    );
    final soonest = events.first.event.id;
    final items = <Widget Function()>[
      for (final section in sections) ...[
        () => EventSectionLabel.of(
          key: ValueKey(section.month),
          strings,
          month: section.month,
          today: today,
        ),
        for (final (i, summary) in section.events.indexed)
          // Keyed by the event, so its card keeps its place in the tree
          // when the list moves while its page is up.
          () => Padding(
            key: ValueKey(summary.event.id),
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.space2),
            child: EventCardOpener(
              tabRoot: AppRoutes.events,
              eventId: summary.event.id,
              card: (context, open) => EventCard(
                summary: summary,
                today: today,
                zone: zone,
                going: goingMembers(summary, crew).length,
                upNext: summary.event.id == soonest,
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
