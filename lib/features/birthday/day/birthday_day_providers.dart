import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/after_home/after_home_show.dart';
import '../../../core/auth/auth_providers.dart';
import '../../../core/launch/brought_back.dart';
import '../../../core/navigation/app_router.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/navigation/route_gate.dart';
import '../birthday_providers.dart';
import 'birthday_envelope_show.dart';
import 'birthday_envelope_watch.dart';
import 'birthday_envelopes.dart';
import 'envelope_memory.dart';
import 'prefs_envelope_memory.dart';

/// Which envelopes have come up on this phone (Decided 14). A test puts
/// `MemoryEnvelopeMemory` in its place.
final envelopeMemoryProvider = Provider<EnvelopeMemory>(
  (ref) => const PrefsEnvelopeMemory(),
);

/// The signed-in person's envelopes today, made fresh for whoever signs
/// in next.
final birthdayEnvelopesProvider = Provider<BirthdayEnvelopes>(
  (ref) => BirthdayEnvelopes(
    personId: ref.watch(currentPersonProvider.select((person) => person?.id)),
    repository: ref.watch(birthdayRepositoryProvider),
    memory: ref.watch(envelopeMemoryProvider),
    opener: ref.watch(birthdayCardOpenerProvider),
  ),
);

/// The envelope as a show of the after-Home gate, first in line. Asked
/// for, it also starts the watch for later landings on Home, and tells it
/// the gate has this open's start.
final birthdayEnvelopeShowProvider = Provider<AfterHomeShow>((ref) {
  ref.watch(birthdayEnvelopeWatchProvider).gated();
  return BirthdayEnvelopeShow(ref.watch(birthdayEnvelopesProvider));
});

/// The watch for a return to the app that lands on Home, for whoever is
/// signed in. Started by the after-Home gate on a cold start, or by Home's
/// card on your birthday when there was none.
final birthdayEnvelopeWatchProvider = Provider<BirthdayEnvelopeWatch>((ref) {
  final router = ref.watch(routerProvider);
  final routes = router.routerDelegate;
  bool homeBare() {
    final landed = routes.currentConfiguration;
    final root = routes.navigatorKey.currentState;
    return ref.read(routeGateProvider).tabsOpen &&
        landed.isNotEmpty &&
        landed.last.matchedLocation == AppRoutes.home &&
        root != null &&
        !root.canPop();
  }

  final watch = BirthdayEnvelopeWatch(
    envelopes: ref.watch(birthdayEnvelopesProvider),
    routes: routes,
    broughtBack: ref.watch(broughtBackProvider),
    homeBare: homeBare,
    over: () => routes.navigatorKey.currentContext,
  );
  ref.onDispose(watch.dispose);
  return watch;
});
