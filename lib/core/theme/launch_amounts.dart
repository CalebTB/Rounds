/// How far things move, scale and fade in the two launch motions.
///
/// Hand-written, like `MotionAmounts`: the tokens name every curve and
/// duration, but not these amounts, which are part of each board's
/// drawing. Each is named once here with the board it comes from.
abstract final class LaunchAmounts {
  /// Each circle starts this far out, in the mark's 120-unit box (Motion 1
  /// `lInL`/`lInR` and Motion 2 `rInL`/`rInR`, `translateX(±44px)` on the
  /// 120 viewBox)…
  static const double circlesApart = 44;

  /// …at this size, around its own centre (`scale(.6)`).
  static const double circlesFrom = 0.6;

  /// The lens pops past its size to this (`lPop`/`rPop`, `scale(1.18)`)…
  static const double lensPeak = 1.18;

  /// …at this point of the pop (60%).
  static const double lensPeakAt = 0.6;

  /// Once the lens is in, the whole mark squashes to this (Motion 1
  /// `lSquash`, `scale(.92)` at 35%)…
  static const double squashLow = 0.92;
  static const double squashLowAt = 0.35;

  /// …and springs past its size to this (`scale(1.04)` at 70%).
  static const double squashHigh = 1.04;
  static const double squashHighAt = 0.7;

  /// The two rings start at this share of the mark's box (Motion 1
  /// `lRing`, `scale(.6)`)…
  static const double ringFrom = 0.6;

  /// …and spread to this (`scale(3.4)`)…
  static const double ringTo = 3.4;

  /// …brightest at this opacity (`opacity:.6`)…
  static const double ringPeak = 0.6;

  /// …at this point of their spread (8%).
  static const double ringPeakAt = 0.08;

  /// Each letter of the name rises from this far below (Motion 1
  /// `lLetter`, `translateY(30px)`).
  static const double letterDrop = 30;

  /// The line and the buttons rise from this far below (Motion 1 `lRise`,
  /// `translateY(24px)`).
  static const double riseDrop = 24;

  /// While the launch mark spins, each circle sits this far out, in the
  /// mark's 120-unit box (Motions 1, 25 and 26, `translateX(±24px)`, the
  /// board's `space-6`)…
  static const double spinApart = 24;

  /// …at this size, around its own centre (`scale(.55)`).
  static const double spinScale = 0.55;

  /// The logo on the launch cover is this many `avatar-lg`s across
  /// (Motions 25 and 26, `calc(var(--avatar-lg) * 2)`).
  static const double coverMarkPerAvatar = 2;

  /// The opening starts as a circle this many `avatar-lg`s in radius,
  /// about the lens (Motion 26 `qOpen`, `circle(calc(var(--avatar-lg) *
  /// .2))`).
  static const double openingFromPerAvatar = 0.2;

  /// Motion 25's opening starts a little wider, the size of its disc as
  /// it appears (`kOpen`: an `avatar-lg` disc at `scale(.45)`, a radius of
  /// 0.225 `avatar-lg`).
  static const double startUpOpeningFromPerAvatar = 0.225;

  /// The mark that flies up to Home's top bar starts this big, in the
  /// middle of the screen (Motion 2, the 120px `.r-fly` box).
  static const double returnMark = 120;
}
