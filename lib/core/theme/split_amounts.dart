/// The amounts money-1's split works with, where no token names them
/// (V2CostOffer, V2CostSplit, Motion 31 · Splitting the cost, and the
/// offer card leaving as Motion 12 · Approve a request does).
///
/// Hand-written, each named once with the board it comes from.
abstract final class SplitAmounts {
  /// The coin on the offer card's `date-tile-lg` square, in points
  /// (V2CostOffer, `<svg width="22">`).
  static const double offerIcon = 22;

  /// Someone left out of the split shows at this opacity (MotionSplit,
  /// `xDim`: `opacity: .45`).
  static const double leftOutOpacity = 0.45;

  /// Not this time slides the offer card this far toward the start edge,
  /// as a share of its own width, as a declined request leaves (Motion 12
  /// · Approve a request, `slideOut` to `translateX(-110%)`).
  static const double offerSlideOff = -1.1;
}
