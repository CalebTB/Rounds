import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock/calendar_day.dart';
import '../../core/clock/phone_time_zone.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_group.dart';
import '../crew/next_birthday.dart';
import '../events/event_card_opener.dart';
import '../events/event_summary.dart';
import '../events/event_words.dart';
import '../events/events_view.dart';
import '../events/going_members.dart';
import 'coming_up.dart';
import 'coming_up_card.dart';
import 'home_birthday_row.dart';

/// Coming up on Home (MvpHome): the `title-2` heading with See all at its
/// end, which opens the Events tab on Upcoming, then a card for each of
/// [events] (`comingUpOf`), `space-2` apart, each growing into its event's
/// page in the Home tab (Motion 14, `EventCardOpener`), with the group's
/// next [birthday] among them by its day (`birthdayPlaceIn`,
/// `HomeBirthdayRow`). With no event after Up next, the birthday is
/// Coming up on its own.
class ComingUpSection extends ConsumerWidget {
  const ComingUpSection({
    super.key,
    required this.events,
    required this.crew,
    required this.personId,
    required this.today,
    required this.zone,
    this.birthday,
  });

  /// In the order they happen; not empty when there is no [birthday].
  final List<EventSummary> events;

  /// The group's next birthday, yours included (`upcomingBirthdays`).
  final UpcomingBirthday? birthday;
  final CrewGroup crew;
  final String personId;
  final CalendarDay today;
  final PhoneTimeZone zone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final next = birthday;
    final rows = <Widget>[
      for (final summary in events) _card(context, strings, summary),
    ];
    if (next != null) {
      rows.insert(
        birthdayPlaceIn(events, next.next.day, zone),
        HomeBirthdayRow(
          key: ValueKey('birthday-${next.member.id}'),
          birthday: next,
          today: today,
          isYou: next.member.id == personId,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeading(
          strings.homeComingUp,
          linkLabel: strings.homeSeeAll,
          onLink: () {
            ref.read(eventsViewProvider.notifier).pick(EventsView.upcoming);
            context.go(AppRoutes.events);
          },
        ),
        for (final (i, row) in rows.indexed)
          Padding(
            key: row.key,
            padding: EdgeInsets.only(top: i == 0 ? 0 : AppSpacing.space2),
            child: row,
          ),
      ],
    );
  }

  /// [summary]'s card, opening its event page.
  Widget _card(
    BuildContext context,
    AppLocalizations strings,
    EventSummary summary,
  ) => EventCardOpener(
    tabRoot: AppRoutes.home,
    eventId: summary.event.id,
    card: (context, open) => ComingUpCard(
      summary: summary,
      today: today,
      zone: zone,
      going: goingHeadcount(summary, crew),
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
