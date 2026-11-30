import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/clock/clock_provider.dart';
import '../../core/clock/time_zone_provider.dart';
import '../../core/state/no_retry.dart';
import 'event_detail.dart';
import 'event_order.dart';
import 'event_summary.dart';
import 'events_repository.dart';
import 'supabase_events_repository.dart';

/// What the event screens and Home read and save events through.
final eventsRepositoryProvider = Provider<EventsRepository>(
  (ref) => SupabaseEventsRepository(Supabase.instance.client),
);

/// The group's upcoming events, by the group's id, in the order they happen
/// on this phone: soonest first, an all-day event before the timed ones on
/// its day. Cancelled ones stay, struck through (Sprint 5); the first one
/// that isn't is Home's Up next (`upNextOf`). Each carries the signed-in
/// person's own answer, the counts and who is going.
///
/// "Upcoming" is read from the clock when it loads: an event stays until
/// its day is over in its own zone (`ends_at`, Sprint 5, decision 8), so
/// one earlier today is still here and yesterday's isn't. A pull down
/// after midnight drops yesterday's.
///
/// A pull down refreshes it with
/// `ref.refresh(upcomingEventsProvider(id).future)`, which throws when the
/// refresh fails. While it refreshes, and after a failed refresh, `.value`
/// is still what was on screen: show it, and only show the error state
/// when there is no value at all. After an event is made or changed, or an
/// answer saves, invalidate it so the list shows it the next time it is
/// read.
final upcomingEventsProvider = FutureProvider.autoDispose
    .family<List<EventSummary>, String>((ref, groupId) async {
      final personId = ref.watch(
        currentPersonProvider.select((person) => person?.id),
      );
      final zone = ref.watch(phoneTimeZoneProvider);
      final now = ref.watch(clockProvider).now();
      final repository = ref.watch(eventsRepositoryProvider);
      final order = phoneOrder(zone);
      final events = [...await repository.upcoming(groupId, now)]
        ..sort((a, b) => order(a.event, b.event));
      return [for (final event in events) EventSummary.of(event, personId)];
    }, retry: noAutomaticRetry);

/// How many past events the Past view reads: the most recently ended. A
/// group meeting every week fills it in about a year; older ones aren't
/// shown (Sprint 5).
const pastEventsShown = 50;

/// The group's past events, by the group's id: those whose day is over
/// (`ends_at`, decision 8), the [pastEventsShown] that ended last, newest
/// first in the order they happened on this phone (`phoneOrder`, turned
/// round). Cancelled ones stay, struck through. Each carries the signed-in
/// person's own answer, the counts and who went.
///
/// Read from the clock when it loads, as [upcomingEventsProvider] is, so
/// an event whose day ends while the tab is open moves here the next time
/// both are read: a pull down, the app back at the front, or the phone's
/// midnight (`freshnessProvider`). Refreshed and shown while it refreshes
/// as [upcomingEventsProvider] is.
final pastEventsProvider = FutureProvider.autoDispose
    .family<List<EventSummary>, String>((ref, groupId) async {
      final personId = ref.watch(
        currentPersonProvider.select((person) => person?.id),
      );
      final zone = ref.watch(phoneTimeZoneProvider);
      final now = ref.watch(clockProvider).now();
      final repository = ref.watch(eventsRepositoryProvider);
      final order = phoneOrder(zone);
      final events = [
        ...await repository.past(groupId, now, limit: pastEventsShown),
      ]..sort((a, b) => order(b.event, a.event));
      return [for (final event in events) EventSummary.of(event, personId)];
    }, retry: noAutomaticRetry);

/// Whether the group has any event at all, past ones included, by the
/// group's id. Home's new-group steps leave once it is true; with no
/// upcoming event left Home shows "No plans yet" instead (decision 9).
///
/// Refreshed by a pull down as [upcomingEventsProvider] is.
final hasAnyEventProvider = FutureProvider.autoDispose.family<bool, String>(
  (ref, groupId) => ref.watch(eventsRepositoryProvider).hasAnyEvent(groupId),
  retry: noAutomaticRetry,
);

/// One event with every answer, by the event's id: the event page, and
/// Edit event's starting values (`EventDraft.fromEvent`).
///
/// Refreshed by a pull down as [upcomingEventsProvider] is. It fails with
/// `EventsFailure(EventsProblem.notFound)` for an event the signed-in
/// person can't see.
final eventDetailProvider = FutureProvider.autoDispose
    .family<EventDetail, String>(
      (ref, eventId) => ref.watch(eventsRepositoryProvider).event(eventId),
      retry: noAutomaticRetry,
    );
