import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tour_memory.dart';
import 'tour_offer.dart';
import 'tour_runner.dart';
import 'tour_stop.dart';
import 'tour_stops.dart';

/// Whether the tour's offer may show after Home arrives: told by
/// `main.dart`. False until told, so an app started without it, as every
/// test is, never sees the offer, as with What's new (tour-1, Builds 18).
/// The Settings row and the tour itself don't read it.
final tourOfferOnProvider = Provider<bool>((ref) => false);

/// Where the offer stands for each person on this phone. In memory until
/// `main.dart` puts the phone's preferences in its place.
final tourMemoryProvider = Provider<TourMemory>((ref) => MemoryTourMemory());

/// What plays the tour. A test puts a fake in its place.
final tourRunnerProvider = Provider<TourRunner>(
  (ref) => TourRunner(stops: ref.watch(tourStopsProvider)),
);

/// What opens the offer. A test puts a fake in its place.
final tourOfferOpenerProvider = Provider<TourOfferOpener>(
  (ref) => const TourOfferOpener(),
);

/// Every stop of the tour, in order (`tourStops`). A test puts stops of
/// its own in its place.
final tourStopsProvider = Provider<List<TourStop>>((ref) => tourStops);
