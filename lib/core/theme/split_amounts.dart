/// The amounts money-1's split works with, where no token names them
/// (V2CostOffer, V2CostSplit, Motion 31 · Splitting the cost).
///
/// Hand-written, each named once with the board it comes from.
abstract final class SplitAmounts {
  /// The coin on the offer card's `date-tile-lg` square, in points
  /// (V2CostOffer, `<svg width="22">`).
  static const double offerIcon = 22;

  /// Someone left out of the split shows at this opacity (MotionSplit,
  /// `xDim`: `opacity: .45`).
  static const double leftOutOpacity = 0.45;
}
