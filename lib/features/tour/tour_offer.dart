import 'package:flutter/widgets.dart';

import '../../core/after_home/after_home_show.dart';

/// Opens the tour's offer, the What's new window alone over the blurred
/// Home (tour-1, Builds 5). Read through `tourOfferOpenerProvider`, so the
/// gate's tests can put a fake in its place.
///
/// Part C fills it.
class TourOfferOpener {
  const TourOfferOpener();

  /// Shows the offer through [door]: rising after setup, already there at
  /// a cold start (Motion 47). Completes true when Show me was tapped, and
  /// false when it was closed any other way. Starting the tour on Show me
  /// is the opener's own (`TourRunner.start`, from `TourStart.offer`).
  Future<bool> open(BuildContext context, AfterHomeDoor door) async => false;
}
