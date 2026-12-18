/// The amounts signing the birthday card is drawn with, where no token
/// names them (Motion 34 · Signing the card, bday-1 Part C).
///
/// Hand-written, each named once with the board it comes from, as
/// `BirthdayAmounts` is. Imported where it is used rather than through
/// `theme.dart`, so the parts built beside this one don't meet it.
abstract final class SignAmounts {
  /// The ring's size as it starts to grow from Sign the card (Motion 34,
  /// `xRing`: `scale(.2)`), a share of `avatar-lg`.
  static const double ringFrom = 0.2;

  /// The ring's opacity as it starts, fading to nothing as it grows
  /// (Motion 34, `xRing`: `opacity: .5`).
  static const double ringOpacity = 0.5;
}
