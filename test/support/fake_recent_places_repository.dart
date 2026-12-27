import 'dart:async';

import 'package:rounds/features/places/places_memory.dart';
import 'package:rounds/features/places/recent_place.dart';
import 'package:rounds/features/places/recent_places_repository.dart';

import 'fake_events_repository.dart';

/// The places of [events]' events, following the server's rules: the
/// caller reads only the events of a group they are in, a cancelled event
/// has no place, and the newest event comes first. Signed out, or with no
/// [events], there are none.
///
/// It doesn't know circles: a test of a circle's event the caller isn't in
/// leaves it out of [events].
///
/// Set [failure] to make every read fail, or [hold] to keep them waiting.
/// [asked] keeps each read.
class FakeRecentPlacesRepository implements RecentPlacesRepository {
  FakeRecentPlacesRepository({this.events, this.caller});

  final FakeEventsRepository? events;
  final String? Function()? caller;

  PlacesFailure? failure;
  Completer<void>? hold;
  final asked = <({String groupId, int limit})>[];

  @override
  Future<List<RecentPlace>> used(String groupId, {required int limit}) async {
    asked.add((groupId: groupId, limit: limit));
    await hold?.future;
    final failed = failure;
    if (failed != null) throw failed;
    final from = events;
    final me = caller?.call();
    if (from == null || me == null) return const [];
    final seen = [
      for (final id in from.eventIds)
        if (from.eventWith(id) case final event?
            when event.groupId == groupId &&
                !event.isCancelled &&
                (event.placeName != null || event.address != null) &&
                from.reaches(me, event))
          event,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return [
      for (final event in seen.take(limit))
        RecentPlace(
          name: event.placeName,
          address: event.address,
          usedAt: event.createdAt,
        ),
    ];
  }
}

/// A phone's memory of recent places, in memory: no phone preferences in
/// a test. [kept] and [off] are by person and group, to set up and to
/// check.
class MemoryPlacesMemory implements PlacesMemory {
  final kept = <(String personId, String groupId), List<RecentPlace>>{};
  final off = <(String personId, String groupId), Map<String, DateTime>>{};

  @override
  Future<List<RecentPlace>?> places(String personId, String groupId) async =>
      kept[(personId, groupId)];

  @override
  Future<void> remember(
    String personId,
    String groupId,
    List<RecentPlace> places,
  ) async => kept[(personId, groupId)] = places;

  @override
  Future<Map<String, DateTime>> removed(
    String personId,
    String groupId,
  ) async => Map.of(off[(personId, groupId)] ?? const {});

  @override
  Future<void> remove(
    String personId,
    String groupId,
    String placeKey,
    DateTime at,
  ) async => (off[(personId, groupId)] ??= {})[placeKey] = at;

  @override
  Future<void> restore(String personId, String groupId, String placeKey) async {
    off[(personId, groupId)]?.remove(placeKey);
  }
}
