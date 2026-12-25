import 'birthday_amounts.dart';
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

  /// How much thicker the chip-in's bar swells at the top of its pop, when
  /// the chip-in reaches its target (Caleb, Dec 18: "a little celebration
  /// pop"). A shape, so it may grow; the words never do.
  static const double chipInPopSwell = 2;

  /// The share of the pop the bar's swell takes; it settles back over the
  /// rest while the confetti is still in the air.
  static const double chipInSwellShare = 0.4;

  /// The share of the pop after which the confetti fades out.
  static const double chipInFadeFrom = 0.55;

  /// The confetti that bursts up out of the full bar, each piece where it
  /// lands as shares of the amount and bar above it, in the card's shapes
  /// and colours. Each starts on the bar, under its own left share.
  static const List<ConfettiPiece> chipInBurst = [
    ConfettiPiece(0.04, 0.30, ConfettiShape.dot, ConfettiTint.coral, -0.6),
    ConfettiPiece(0.14, 0.05, ConfettiShape.bar, ConfettiTint.sunny, 0.3),
    ConfettiPiece(0.24, 0.40, ConfettiShape.square, ConfettiTint.mint, 0.7),
    ConfettiPiece(0.34, 0.12, ConfettiShape.dot, ConfettiTint.lavender, 0),
    ConfettiPiece(0.44, 0.34, ConfettiShape.bar, ConfettiTint.coral, -0.4),
    ConfettiPiece(0.54, 0.02, ConfettiShape.square, ConfettiTint.sunny, 0.9),
    ConfettiPiece(0.63, 0.26, ConfettiShape.dot, ConfettiTint.mint, 0),
    ConfettiPiece(0.72, 0.08, ConfettiShape.bar, ConfettiTint.lavender, 0.5),
    ConfettiPiece(0.80, 0.38, ConfettiShape.square, ConfettiTint.coral, -0.8),
    ConfettiPiece(0.88, 0.14, ConfettiShape.dot, ConfettiTint.sunny, 0),
    ConfettiPiece(0.95, 0.32, ConfettiShape.bar, ConfettiTint.mint, -0.2),
  ];
}
