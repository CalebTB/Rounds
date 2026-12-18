import 'generated/app_spacing.dart';

/// The amounts the tour is drawn with, where no token names them
/// (V2TourStop and the other stop boards, V2TourLarge; the Tip component).
///
/// Hand-written, each named once with the board it comes from, as
/// `WhatsNewAmounts` is (tour-1 plan, Decided 2). The dots under a tip are
/// What's new's (`WhatsNewAmounts.dot`, `dotGap`, `dotCurrentWidth`).
abstract final class TourAmounts {
  /// The room the clear spot leaves round the control (`space-1`, 4
  /// points), its corners following the control's.
  static const double spotRoom = AppSpacing.space1;

  /// The coral ring round the clear spot
  /// (`box-shadow: 0 0 0 2px var(--coral)`), as What's new's pictures
  /// draw it…
  static const double ringWidth = 2;

  /// …and its `coral-tint` halo, measured from the spot's edge
  /// (`0 0 0 6px var(--coral-tint)`).
  static const double ringHalo = 6;

  /// The tip's inset from each side of the screen
  /// (`left: var(--space-4); right: var(--space-4)`).
  static const double tipInset = AppSpacing.space4;

  /// From the clear spot's edge to the tip's facing edge (V2TourStop: the
  /// spot ends at 98, the tip starts at 116; V2TourStopLow and
  /// V2TourStopTab the same, above).
  static const double tipGap = 18;

  /// The pointer on the tip's edge facing the control, a square turned
  /// 45° (`width: var(--space-4); transform: rotate(45deg)`)…
  static const double pointerSize = AppSpacing.space4;

  /// …standing this far out from the tip's edge (`top: -7px`)…
  static const double pointerOut = 7;

  /// …with its corners rounded this much (`border-radius: 3px`).
  static const double pointerRadius = 3;

  /// A tab bar stop's clear spot reaches this far past the tab's icon and
  /// label on each side, wider than tall as the tab stop boards draw it
  /// (V2TourStopEvents, V2TourStopTab, V2TourStopLast: a 72 × 44 spot
  /// round a tab's icon and label). Tour-1 close.
  static const double tabSpotSide = AppSpacing.space3;

  /// The ring pops onto its control from this scale, as it fades in
  /// (MotionTourStops, `tPopA`: `transform: scale(1.15)`). Part B.
  static const double ringPopFrom = 1.15;
}
