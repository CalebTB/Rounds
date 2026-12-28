import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/freshness.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import '../photos/cover/event_covers.dart';
import '../crew/next_birthday.dart';
import 'event_navigation.dart';
import 'events_list.dart';
import 'events_providers.dart';
import 'events_skeleton.dart';
import 'no_plans_state.dart';

/// The Events tab's Upcoming view, for the group with [groupId] (MvpEvents,
/// MvpEventsEmpty): its upcoming events under This week and each month,
/// and the group, for the faces, the empty state's words and the
/// birthdays within the month, which sit among the events by their day
/// (`birthdaysSoon`, Caleb, Dec 2). With no events and no such birthday,
/// "No plans yet" and Start an event, naming the group; with only
/// birthdays, the list of them, and New event stays in the top bar.
///
/// The first load shows the skeleton, after the quiet start; a failed one
/// shows the error state with Try again (`LoadView`). Pull down to refresh
/// (Motion 13): the list stays while it refreshes, and when that fails or
/// gives up a toast says so (Sprint 1, decision 12); on the error state a
/// pull down tries again, as on Home and Crew. When the app comes back to
/// the front, or the phone's day turns while it is open, the events load
/// again quietly (`freshnessProvider`), the past ones too, so an event
/// whose day is over moves to Past.
class UpcomingEventsView extends ConsumerWidget {
  const UpcomingEventsView({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final events = ref.watch(upcomingEventsProvider(groupId));
    final crew = ref.watch(crewGroupProvider(groupId));
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final scroll = ref.watch(tabScrollProvider(AppRoutes.events));
    final personId = ref.watch(
      currentPersonProvider.select((person) => person?.id),
    );
    // Back at the front, or past midnight: load again quietly, so past
    // events leave and new ones show (decision 9).
    ref.listen(freshnessProvider, (_, _) {
      ref
        ..invalidate(upcomingEventsProvider(groupId))
        ..invalidate(pastEventsProvider(groupId))
        ..invalidate(eventCoversProvider);
    });
    final loads = [events, crew];
    // The cards wait for their covers, and show without them if they fail.
    final coversKnown = ref.watch(eventCoversKnownProvider);
    return LoadView(
      hasContent: coversKnown && loads.every((load) => load.hasValue),
      failed: loads.any((load) => load.hasError && !load.hasValue),
      working: !coversKnown || loads.any((load) => load.isLoading),
      onRefresh: () {
        // What moved out of Upcoming lands in Past the next time it shows.
        ref
          ..invalidate(pastEventsProvider(groupId))
          ..invalidate(eventCoversProvider);
        return Future.wait([
          ref.refresh(upcomingEventsProvider(groupId).future),
          ref.refresh(crewGroupProvider(groupId).future),
        ]);
      },
      content: (context) {
        final upcoming = events.requireValue;
        final group = crew.requireValue;
        final birthdays = birthdaysSoon(group.members, today: today);
        // A birthday within the month shows rather than "No plans yet".
        if (upcoming.isEmpty && birthdays.isEmpty) {
          return AppCenteredBody(
            controller: scroll,
            child: NoPlansState(
              groupName: group.name,
              onStart: () => openNewEvent(context),
            ),
          );
        }
        return EventsList(
          events: upcoming,
          birthdays: birthdays,
          crew: group,
          today: today,
          zone: zone,
          personId: personId,
          controller: scroll,
        );
      },
      loading: (context) => const EventsSkeleton(),
      failure: (context, {required onRetry, required retrying}) =>
          AppCenteredBody(
            child: ErrorState(
              title: strings.eventsLoadFailedTitle,
              message: strings.eventsLoadFailedMessage,
              retrying: retrying,
              onRetry: onRetry,
            ),
          ),
      // Only what hasn't loaded is asked again.
      onRetry: () {
        if (!events.hasValue) ref.invalidate(upcomingEventsProvider(groupId));
        if (!crew.hasValue) ref.invalidate(crewGroupProvider(groupId));
      },
    );
  }
}
