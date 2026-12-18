/// The amounts the birthday card is drawn with, where no token names them
/// (V2BdayEnvelope, V2BdayCardOpen, Motion 49).
///
/// Hand-written, each named once with the board it comes from, as
/// `TourAmounts` is (bday-1 plan, Part G). Part D adds the envelope's and
/// the confetti's other amounts here as it draws them.
abstract final class BirthdayAmounts {
  /// The envelope's least height in the window, the plum envelope under
  /// its flap (V2BdayEnvelope: `min-height: 160px`). It grows with the
  /// window, never shrinks below this.
  static const double envelopeMinHeight = 160;

  /// How many pieces of confetti fall over the card's greeting
  /// (V2BdayCardOpen and V2BdayCardThanks: sixteen, each turned by a share
  /// of `confetti-turn`).
  static const int confettiCount = 16;
}
