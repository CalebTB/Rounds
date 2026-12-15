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
import '../events/event_card.dart';
import '../events/event_summary.dart';
import '../events/event_words.dart';
import '../events/events_providers.dart';
import '../events/going_members.dart';

/// The event a headcount became, in the crew chat (V2HeadcountDone; Chat
/// piece 2, Builds 14): the Events tab's own card (`EventCard`), with its
/// date tile, its name, "Sat, Dec 19 · 4 going" and your answer. Tapping
/// it opens the event inside the Crew tab (`AppRoutes.eventFromCrewChat`),
/// where the event page and everything it opens (who's coming, the bring
/// list, its chat) live, with the tab bar: the crew chat covers the tab
/// bar, so the page can't open over it as Motion 14 opens it in a tab
/// (Caleb's simulator test, Dec 14). Its back names the crew chat and goes
/// back to it (Caleb, Dec 15). A
/// cancelled event shows as cancelled, as on the Events tab: its tile
/// grey, its name struck through, who cancelled it and Cancelled.
///
/// It comes in with the event read, fading in over `durationFast`; an
/// event the reader can't read shows nothing.
class HeadcountEventCard extends ConsumerWidget {
  const HeadcountEventCard({
    super.key,
    required this.eventId,
    required this.crew,
    required this.viewerId,
    required this.zone,
    required this.today,
  });

  final String eventId;
  final CrewGroup crew;
  final String? viewerId;
  final PhoneTimeZone zone;
  final CalendarDay today;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = AppLocalizations.of(context);
    final detail = ref.watch(eventDetailProvider(eventId)).value;
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    final event = detail?.event;
    return KeptSwitcher(
      duration: fade.duration,
      switchInCurve: fade.curve,
      switchOutCurve: fade.curve,
      child: detail == null || event == null || event.hasNoDay
          ? const SizedBox.shrink()
          : Builder(
              key: ValueKey(eventId),
              builder: (context) {
                final summary = EventSummary.of(detail, viewerId);
                return EventCard(
                  summary: summary,
                  today: today,
                  zone: zone,
                  going: goingHeadcount(summary, crew),
                  upNext: false,
                  cancelledLine: event.isCancelled
                      ? eventCancelledLine(
                          words,
                          event,
                          crew: crew,
                          personId: viewerId,
                        )
                      : null,
                  onOpen: () =>
                      context.go(AppRoutes.eventFromCrewChat(crew.id, eventId)),
                );
              },
            ),
    );
  }
}
