import '../../../core/theme/theme.dart';
import '../tour_anchor.dart';

/// Each control's own corner radius, which the clear spot's corners follow
/// with its room added (Tip README; the stop boards): the round and pill
/// controls are pills, Coming up's answers `radius-md` (the spot's 20),
/// the cards on Crew `radius-lg` (the spot's 24), and a tab bar item's
/// icon and label, which have no shape of their own, `radius-sm` (the
/// spot's `radius-md`).
///
/// A new anchor gets its corner here: the switch won't build without it.
double tourSpotCorner(TourAnchorId anchor) => switch (anchor) {
  TourAnchorId.groupSelector ||
  TourAnchorId.bell ||
  TourAnchorId.newEvent => AppRadii.radiusPill,
  TourAnchorId.homeReply => AppRadii.radiusMd,
  TourAnchorId.tabEvents ||
  TourAnchorId.tabCrew ||
  TourAnchorId.tabMoney => AppRadii.radiusSm,
  TourAnchorId.crewChat || TourAnchorId.crewCircles => AppRadii.radiusLg,
};
