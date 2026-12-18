import 'package:flutter/foundation.dart';

import '../tour_memory.dart';
import '../tour_stop.dart';

/// Whether the tour's offer is due now (tour-1, Builds 2): `main.dart` has
/// turned it on ([on]), the memory says it is owed ([state]), the person
/// is in a group and not inside a one-off ([inGroup]), and at least one
/// stop can show ([stopsThatShow]). Whether the open is plain (the tabs
/// open, Home on top, no push or link) is the after-Home gate's, and
/// whether something else showed first is its order.
///
/// The deep dive's "When it shows and when it doesn't" table is tested
/// row by row against this and the gate (`tour_offer_rule_test.dart`,
/// `tour_offer_start_test.dart`).
bool tourOfferDue({
  required bool on,
  required TourOfferState state,
  required bool inGroup,
  required int stopsThatShow,
}) => on && state == TourOfferState.due && inGroup && stopsThatShow > 0;

/// The stops in [stops] that show for this person and group now, in
/// order: those whose `showsWhen` holds, read through [read], on any kind
/// of phone or on [platform]'s.
List<TourStop> stopsThatShow(
  List<TourStop> stops,
  TourRead read, {
  TargetPlatform? platform,
}) {
  final phone = platform ?? defaultTargetPlatform;
  return [
    for (final stop in stops)
      if ((stop.onlyOn == null || stop.onlyOn == phone) && stop.showsWhen(read))
        stop,
  ];
}
