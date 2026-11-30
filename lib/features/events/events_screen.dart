import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/auth/account_button.dart';
import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/freshness.dart';
import '../../core/clock/phone_today.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/tab_scroll.dart';
import '../../core/setup/setup_gate.dart';
import '../../core/state/while_shown.dart';
import '../../core/widgets/widgets.dart';
import '../../l10n/generated/app_localizations.dart';
import '../crew/crew_providers.dart';
import 'event_navigation.dart';
import 'events_list.dart';
import 'events_providers.dart';
import 'events_skeleton.dart';
import 'live_answers.dart';
import 'new_event_button.dart';
import 'no_plans_state.dart';

/// The Events tab (MvpEvents, MvpEventsEmpty): "Events" pinned in the top
/// bar with the "+" for a new event and your avatar, then the upcoming
/// events under This week and each month. With none, "No plans yet" and
/// Start an event, naming the group.
///
/// No Upcoming | Past switch until past events come (Sprint 2, decision
/// 8). A cancelled event stays in the list, struck through, with its chip
/// (Sprint 5); no "Picking a day" rows until Sprint 7.
///
/// The first load shows the skeleton, after the quiet start; a failed one
/// shows the error state with Try again (`LoadView`). Pull down to refresh
/// (Motion 13): the list stays while it refreshes, and when that fails or
/// gives up a toast says so (Sprint 1, decision 12); on the error state a
/// pull down tries again, as on Home and Crew. When the app comes back to
/// the front, or the phone's day turns while it is open, the events load
/// again quietly (`freshnessProvider`). While the tab shows, answers are
/// heard live, and the cards' counts follow without a pull down
/// (`liveGroupAnswersProvider`, `WhileShown`).
class EventsScreen extends ConsumerWidget {
  const EventsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final groupId = ref.watch(currentGroupIdProvider);
    return AppScreen(
      topBar: AppTopBar.tabRoot(
        title: strings.tabEvents,
        actions: const [NewEventButton(), AccountButton()],
      ),
      body: groupId == null
          ? const EventsSkeleton()
          : WhileShown(
              listen: liveGroupAnswersProvider(groupId),
              child: _EventsBody(key: ValueKey(groupId), groupId: groupId),
            ),
    );
  }
}

/// The tab under its bar, for the group with [groupId]: its upcoming events
/// and the group, for the faces and the empty state's words.
class _EventsBody extends ConsumerWidget {
  const _EventsBody({super.key, required this.groupId});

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
    ref.listen(
      freshnessProvider,
      (_, _) => ref.invalidate(upcomingEventsProvider(groupId)),
    );
    final loads = [events, crew];
    return LoadView(
      hasContent: loads.every((load) => load.hasValue),
      failed: loads.any((load) => load.hasError && !load.hasValue),
      working: loads.any((load) => load.isLoading),
      onRefresh: () => Future.wait([
        ref.refresh(upcomingEventsProvider(groupId).future),
        ref.refresh(crewGroupProvider(groupId).future),
      ]),
      content: (context) {
        final upcoming = events.requireValue;
        final group = crew.requireValue;
        if (upcoming.isEmpty) {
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
