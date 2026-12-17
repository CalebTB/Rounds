import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/tour/tour_offer_show.dart';
import '../../features/whats_new/whats_new_providers.dart';
import '../auth/auth_providers.dart';
import 'after_home_gate.dart';
import 'after_home_show.dart';
import 'plain_start.dart';

/// Everything that may show once Home has arrived, one line each, in any
/// order: the gate puts them in line by `AfterHomeShow.order`. The tour's
/// offer (`tour-1`, order 10) goes ahead of What's new (20), so it goes
/// first (Decided 7).
final afterHomeShowsProvider = Provider<List<AfterHomeShow>>(
  (ref) => [ref.watch(tourOfferShowProvider), ref.watch(whatsNewShowProvider)],
);

/// The one after-Home gate for each person who signs in, as
/// `FirstArrival` is: one open, one show at most. Home reads it as soon
/// as it is built on a cold start or on its first arrival after setup, so
/// the gate watches the open from then on (`PlainStartWatch`).
final afterHomeGateProvider = Provider<AfterHomeGate>((ref) {
  ref.watch(currentPersonProvider.select((person) => person?.id));
  final watch = PlainStartWatch(ref);
  ref.onDispose(watch.dispose);
  return AfterHomeGate(ref.watch(afterHomeShowsProvider), plain: watch.plain);
});
