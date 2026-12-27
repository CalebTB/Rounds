import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/auth/auth_providers.dart';
import '../../core/state/no_retry.dart';
import '../../core/theme/place_amounts.dart';
import 'places_memory.dart';
import 'prefs_places_memory.dart';
import 'recent_place.dart';
import 'recent_places_repository.dart';
import 'supabase_recent_places_repository.dart';

/// Where the Where sheet reads the places a group's events were at.
final recentPlacesRepositoryProvider = Provider<RecentPlacesRepository>(
  (ref) => SupabaseRecentPlacesRepository(Supabase.instance.client),
);

/// What this phone keeps about each group's recent places.
final placesMemoryProvider = Provider<PlacesMemory>(
  (ref) => const PrefsPlacesMemory(),
);

/// The recent places the Where sheet offers for the group with this id
/// (V2Where; places-1, Builds 2): the places of its events the signed-in
/// person can see, one of each, the most recently used first, without the
/// ones they took off the list on this phone, `PlaceAmounts.shown` at
/// most. A place taken off comes back once an event is made at it after
/// that.
///
/// It gives the phone's own copy first, at once and with no connection,
/// then what the server has now, which becomes the copy. An empty copy
/// isn't given: the first place a group uses should be there the next
/// time the sheet opens, so that waits for the server. When the server
/// can't be read the copy stands; with nothing in the copy either there
/// are none. It never fails: recent places are a shortcut, and the sheet
/// still takes the person's own words.
///
/// Read afresh each time the sheet opens. Signed out, there are none.
final recentPlacesProvider = StreamProvider.autoDispose
    .family<List<RecentPlace>, String>((ref, groupId) async* {
      final personId = ref.watch(
        currentPersonProvider.select((person) => person?.id),
      );
      if (personId == null) {
        yield const [];
        return;
      }
      final memory = ref.watch(placesMemoryProvider);
      final repository = ref.watch(recentPlacesRepositoryProvider);
      final removed = await memory.removed(personId, groupId);
      List<RecentPlace> offered(List<RecentPlace> places) => [
        for (final place in places)
          if (!_isOff(place, removed[place.key])) place,
      ].take(PlaceAmounts.shown).toList();

      final kept = await memory.places(personId, groupId);
      final copy = kept == null ? const <RecentPlace>[] : offered(kept);
      if (copy.isNotEmpty) yield copy;
      try {
        final now = onePerPlace(
          await repository.used(groupId, limit: PlaceAmounts.eventsRead),
        ).take(PlaceAmounts.remembered).toList();
        await memory.remember(personId, groupId, now);
        yield offered(now);
      } on PlacesFailure {
        if (copy.isEmpty) yield const [];
      }
    }, retry: noAutomaticRetry);

/// Whether [place] is off the list: removed, with no event at it since.
bool _isOff(RecentPlace place, DateTime? removedAt) =>
    removedAt != null && !place.usedAt.isAfter(removedAt);
