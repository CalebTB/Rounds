import 'package:flutter/widgets.dart';

/// What started the tour.
enum TourStart {
  /// Show me, on the offer.
  offer,

  /// The Take the tour row in Settings.
  settings,
}

/// Plays the tour: dims the screen and walks the stops that show, from the
/// first (tour-1, Builds 10). Read through `tourRunnerProvider`, so the
/// offer's and Settings' tests can put a fake in its place.
///
/// Part B fills it.
class TourRunner {
  const TourRunner();

  /// Plays the tour over [context]'s app from its first stop, and
  /// completes once it has ended: on Skip, Done, Android's back gesture,
  /// or with no stop to show.
  Future<void> start(BuildContext context, {required TourStart from}) async {}
}
