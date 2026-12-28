/// The amounts splitting what Rounds+ cost works with, where no token names
/// them (plus-3 Part B: V2PlusSplit and its states, V2PlusThanksSplit,
/// V2PlusRenewAsk, Motion 70).
///
/// Hand-written, each named once with the board it comes from.
abstract final class PassSplitAmounts {
  /// The app icon beside "Rounds+ for The Usuals", in points (V2PlusSplit,
  /// `width: 40px`).
  static const double mark = 40;

  /// From this text size the card at the top drops the app icon, as
  /// V2PlusSplitLarge draws it at the largest size.
  static const double noMarkFromTextScale = 2;

  /// The coin on the offer's `date-tile` square, in points
  /// (V2PlusThanksSplit, `<svg width="20">`).
  static const double coin = 20;

  /// The check where the offer was, once it is split, in points
  /// (V2PlusThanksDone, `<svg width="22">`).
  static const double doneCheck = 22;

  /// The face of someone left out shows at this opacity
  /// (V2PlusSplitLeftOut, `opacity: .4`).
  static const double leftOutFace = 0.4;

  /// The least a typed amount's box is, across and down, in points
  /// (V2PlusSplitUneven, `min-width: 86px; min-height: 40px`).
  static const double shareBoxWidth = 86;
  static const double shareBoxHeight = 40;
}
