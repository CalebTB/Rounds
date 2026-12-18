import 'generated/app_spacing.dart';

/// The amounts friends' birthday screens are drawn with, where no token
/// names them (V2BdayCrew, V2BdayHome, V2BdayHomeLast, V2BdayHomeToday;
/// bday-1, Part B). Hand-written, each named once with its board.
abstract final class BirthdayPlanAmounts {
  /// The gift mark beside the date on a Crew tile with an open plan, in
  /// points (V2BdayCrew, `<svg width="14">`). The icon tokens stop at
  /// `icon-sm`, 18.
  static const double crewGiftMark = 14;

  /// The icon on a Home birthday card's `date-tile-lg` square, in points
  /// (V2BdayHome, V2BdayHomeLast, V2BdayHomeToday: `<svg width="22">`).
  static const double homeCardIcon = 22;

  /// The most signers' faces Home's card the day before shows
  /// (V2BdayHomeLast draws five); its line says how many signed.
  static const int signerFacesShown = 5;

  /// Each signer's face sits this far over the one before it
  /// (V2BdayHomeLast, `margin-left: calc(var(--space-1) * -1.5)`).
  static const double signerFaceOverlap = AppSpacing.space1 * 1.5;
}
