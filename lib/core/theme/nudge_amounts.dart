/// The amounts Who hasn't works with, where no token names them
/// (V2NudgeWho, Motion 32 · Nudge all).
///
/// Hand-written, each named once with the board it comes from.
abstract final class NudgeAmounts {
  /// The tick inside the round badge that pops on a nudged tile
  /// (MotionNudge, `<svg width="14">`).
  static const double tickIcon = 14;

  /// The badge's room around the tick: the badge is 2px wider than
  /// `space-5` (MotionNudge, `width: calc(var(--space-5) + 2px)`, 22), so
  /// `(22 - 14) / 2` on each side, inside its 2px `bg` ring.
  static const double tickPad = 4;

  /// How far the badge sits out past the tile's top and end corner: half
  /// of `space-2` (MotionNudge, `top: calc(var(--space-2) * -0.5)`).
  static const double tickOut = 4;
}
