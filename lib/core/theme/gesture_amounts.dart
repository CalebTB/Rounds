/// When a drag counts as a fling or as far enough.
///
/// Hand-written: no board draws these. They are Flutter's own values for
/// the same gestures, named once here so the sheet and the back swipe
/// behave like the phone's.
abstract final class GestureAmounts {
  /// A sheet flung down faster than this, in points a second, closes
  /// (Flutter's bottom sheet uses the same).
  static const double sheetFlingSpeed = 700;

  /// A sheet let go with less than this share of it showing closes.
  static const double sheetCloseBelow = 0.5;

  /// A back swipe flung faster than this many screen widths a second goes
  /// its way (Flutter's iOS back swipe uses the same)…
  static const double backFlingWidthsPerSecond = 1;

  /// …otherwise it goes back once the screen is past this share of the way.
  static const double backPastShare = 0.5;
}
