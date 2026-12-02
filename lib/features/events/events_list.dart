import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/next_birthday.dart';
import '../home/home_birthday_row.dart';
import 'event_card.dart';
import 'event_card_opener.dart';
import 'event_order.dart';
import 'event_section_label.dart';
import 'event_summary.dart';
import 'event_words.dart';
import 'going_members.dart';
import 'upcoming_sections.dart';

/// The Events tab once its events have loaded (MvpEvents): under THIS
/// WEEK, then each month, a card for each upcoming event, `space-2` apart,
/// soonest first. The soonest that isn't cancelled has the screen's one
/// coral tile (`upNextOf`); a cancelled one stays, struck through, with
/// its chip.
///
/// Each of [birthdays], those within the month (`birthdaysSoon`), sits
/// among the events by its day (`upcomingSections`), drawn as Home's
/// birthday row (`HomeBirthdayRow`): the sunny tile, "Jordan's birthday"
/// or "Your birthday" and the day line, with no RSVP, no chip and nothing
/// to open, `space-2` from the cards as they are from each other (Caleb,
/// Dec 2; no board draws one here).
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
    this.birthdays = const [],
    required this.crew,
    required this.today,
    required this.zone,
    required this.personId,
    this.controller,
  });

  /// In the order they happen (`upcomingEventsProvider`). Empty only when
  /// [birthdays] isn't.
  final List<EventSummary> events;

  /// The birthdays within the month, soonest first (`birthdaysSoon`).
  final List<UpcomingBirthday> birthdays;

  /// The group, for who is going.
  final CrewGroup crew;
  final CalendarDay today;
  final PhoneTimeZone zone;

  /// Who is signed in, for "Cancelled by you".
  final String? personId;

  /// The tab's scroll position, so tapping Events again goes to the top.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final index = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final sections = upcomingSections(
      events,
      birthdays,
      today: today,
      zone: zone,
      // Flutter counts from Sunday, 0; a DateTime from Monday, 1.
      firstWeekday: index == 0 ? DateTime.sunday : index,
    );
    final soonest = upNextOf(events)?.event.id;
    final items = <Widget Function()>[
      for (final section in sections) ...[
        () => EventSectionLabel.of(
          key: ValueKey(section.month),
          strings,
          month: section.month,
          today: today,
        ),
        for (final (i, entry) in section.entries.indexed)
          () => Padding(
            // Keyed by the event, so its card keeps its place in the tree
            // when the list moves while its page is up.
            key: switch (entry) {
              UpcomingEventEntry(:final summary) => ValueKey(summary.event.id),
              UpcomingBirthdayEntry(:final birthday) => ValueKey(
                'birthday-${birthday.member.id}',
              ),
            },
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.space2),
            child: switch (entry) {
              UpcomingEventEntry(:final summary) => _card(
                strings,
                summary,
                upNext: summary.event.id == soonest,
              ),
              UpcomingBirthdayEntry(:final birthday) => HomeBirthdayRow(
                birthday: birthday,
                today: today,
                isYou: birthday.member.id == personId,
              ),
            },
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

  /// [summary]'s card, growing into its event's page (Motion 14).
  Widget _card(
    AppLocalizations strings,
    EventSummary summary, {
    required bool upNext,
  }) => EventCardOpener(
    tabRoot: AppRoutes.events,
    eventId: summary.event.id,
    card: (context, open) => EventCard(
      summary: summary,
      today: today,
      zone: zone,
      going: goingHeadcount(summary, crew),
      upNext: upNext,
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
  );
}
