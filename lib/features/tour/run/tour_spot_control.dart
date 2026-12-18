import 'package:flutter/widgets.dart';

import '../../../core/theme/theme.dart';
import '../tour_anchor.dart';

/// The rectangle a stop's clear spot is drawn round: the anchored control
/// as it is, except a tab bar item, whose anchor holds only its icon and
/// label, which the spot reaches past on each side by
/// `TourAmounts.tabSpotSide`, as the tab stop boards draw it.
Rect tourSpotControl(TourAnchorId anchor, Rect control) => switch (anchor) {
  TourAnchorId.tabEvents ||
  TourAnchorId.tabCrew ||
  TourAnchorId.tabMoney => Rect.fromLTRB(
    control.left - TourAmounts.tabSpotSide,
    control.top,
    control.right + TourAmounts.tabSpotSide,
    control.bottom,
  ),
  TourAnchorId.groupSelector ||
  TourAnchorId.bell ||
  TourAnchorId.newEvent ||
  TourAnchorId.homeReply ||
  TourAnchorId.crewChat ||
  TourAnchorId.crewCircles => control,
};
