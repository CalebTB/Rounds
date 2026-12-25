import '../theme/timing.dart';

/// How long after Home's content first shows, on its first arrival after
/// setup, the after-Home gate's second door opens (tour-1, Builds 3 and
/// Motion 47): `TourOfferTiming.afterHomeShows`, 1.5 seconds, so the
/// tour's offer rises while Motion 23's "You're in" toast is still up and
/// the toast slides away under the offer's blur (Caleb, Dec 18, 2026,
/// after trying it on the simulator: waiting for the whole toast and a
/// beat, about 4.5 seconds, was too long). The same with Reduce Motion.
Duration afterSetupWait() => TourOfferTiming.afterHomeShows;
