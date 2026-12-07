import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/clock/clock_provider.dart';
import '../../../core/theme/timing.dart';
import '../../crew/crew_providers.dart';
import '../../events/events_providers.dart';
import '../../money/money_providers.dart';
import 'saved_plans.dart';
import 'saved_plans_saver.dart';
import 'saved_plans_store.dart';
import 'no_saved_plans_store.dart';

/// One person's plans for one group.
typedef SavedPlansKey = ({String personId, String groupId});

/// Home's last load, kept on the phone for opening offline (Sprint 15):
/// the phone's storage, told by `main.dart`. Until told it keeps nothing,
/// so an app started without it, as every test is, never waits on the
/// phone's storage.
final savedPlansStoreProvider = Provider<SavedPlansStore>(
  (ref) => const NoSavedPlansStore(),
);

/// The person's saved plans for their group, or null when there are none,
/// they are for another group, or they can't be read in the loading wait.
/// Read again after each save, so the banner's time is the last one.
final savedPlansProvider = FutureProvider.autoDispose
    .family<SavedPlans?, SavedPlansKey>((ref, key) async {
      final store = ref.watch(savedPlansStoreProvider);
      try {
        final saved = await store
            .read(key.personId, key.groupId)
            .timeout(LoadingTiming.giveUpAfter);
        return saved?.groupId == key.groupId ? saved : null;
      } catch (_) {
        return null;
      }
    });

/// While Home shows, saves its plans each time its three reads have all
/// landed with nothing still loading, with Balances' money overview when
/// it has one.
final savingPlansProvider = Provider.autoDispose.family<void, SavedPlansKey>((
  ref,
  key,
) {
  final saver = SavedPlansSaver(
    store: ref.watch(savedPlansStoreProvider),
    clock: ref.watch(clockProvider),
    onSaved: () {
      if (ref.mounted) ref.invalidate(savedPlansProvider(key));
    },
  );
  final groupRead = crewGroupProvider(key.groupId);
  final anyRead = hasAnyEventProvider(key.groupId);
  final upcomingRead = upcomingEventsProvider(key.groupId);

  void save() {
    final group = ref.read(groupRead);
    final hasAnyEvent = ref.read(anyRead);
    final upcoming = ref.read(upcomingRead);
    final reads = [group, hasAnyEvent, upcoming];
    if (reads.any((read) => read.isLoading || !read.hasValue)) return;
    unawaited(
      saver.save(
        (now) => SavedPlans(
          personId: key.personId,
          groupId: key.groupId,
          group: group.requireValue,
          hasAnyEvent: hasAnyEvent.requireValue,
          upcoming: upcoming.requireValue,
          money: ref.read(moneyOverviewProvider).value,
          savedAt: now,
        ),
      ),
    );
  }

  ref.listen(groupRead, (_, _) => save());
  ref.listen(anyRead, (_, _) => save());
  ref.listen(upcomingRead, (_, _) => save());
  ref.listen(moneyOverviewProvider, (_, _) => save());
  save();
});
