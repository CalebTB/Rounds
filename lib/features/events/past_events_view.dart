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
import '../photos/cover/event_photo_counts.dart';
import 'events_providers.dart';
import 'events_skeleton.dart';
import 'no_plans_state.dart';
import 'past_events_list.dart';

/// The Events tab's Past view, for the group with [groupId]
/// (MvpEventsPast): the events whose day is over, under each month,
/// newest first (`PastEventsList`). With none yet, the empty state says
/// when something will show up, with no button, since nobody can make an
/// event past (EmptyState README).
///
/// It reads them each time it shows, so an event whose day ended while
/// Upcoming showed is here. Loading, failing, pulling down and loading
/// again quietly go as on Upcoming (`UpcomingEventsView`): the skeleton
/// after the quiet start, the error state with Try again, a toast when a
/// pull down fails.
class PastEventsView extends ConsumerWidget {
  const PastEventsView({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context);
    final events = ref.watch(pastEventsProvider(groupId));
    final crew = ref.watch(crewGroupProvider(groupId));
    final zone = ref.watch(phoneTimeZoneProvider);
    final today = PhoneToday.of(ref.watch(clockProvider), zone).day;
    final scroll = ref.watch(tabScrollProvider(AppRoutes.events));
    final personId = ref.watch(
      currentPersonProvider.select((person) => person?.id),
    );
    // Back at the front, or past midnight: an event may have just ended.
    ref.listen(freshnessProvider, (_, _) {
      ref
        ..invalidate(pastEventsProvider(groupId))
        ..invalidate(upcomingEventsProvider(groupId))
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
        // What moved here leaves Upcoming the next time it shows.
        ref
          ..invalidate(upcomingEventsProvider(groupId))
          ..invalidate(eventCoversProvider);
        refreshEventPhotoCounts(ref, groupId);
        return Future.wait([
          ref.refresh(pastEventsProvider(groupId).future),
          ref.refresh(crewGroupProvider(groupId).future),
        ]);
      },
      content: (context) {
        final past = events.requireValue;
        if (past.isEmpty) {
          return AppCenteredBody(
            controller: scroll,
            child: EmptyState(
              // Spaced as Upcoming's "No plans yet", under the same switch.
              padding: NoPlansState.padding,
              title: strings.eventsPastEmptyTitle,
              message: strings.eventsPastEmptyMessage,
            ),
          );
        }
        return PastEventsList(
          events: past,
          crew: crew.requireValue,
          today: today,
          zone: zone,
          personId: personId,
          photoCounts: ref.watch(eventPhotoCountsProvider(groupId)),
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
      onRetry: () {
        if (!events.hasValue) ref.invalidate(pastEventsProvider(groupId));
        if (!crew.hasValue) ref.invalidate(crewGroupProvider(groupId));
      },
    );
  }
}
