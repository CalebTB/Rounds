/// How far things move, scale and dim in the motions the boards draw.
///
/// Hand-written: the tokens name every curve and duration, but not these
/// amounts, which are part of each motion's drawing. Each is named once
/// here with the board it comes from.
abstract final class MotionAmounts {
  /// Everything tappable presses to this scale (design/system/README.md,
  /// Motion; Motion 11 · Press feedback, `scale(.95)`).
  static const double pressScale = 0.95;

  /// …and dims to this brightness while held (Motion 11 · Press feedback,
  /// `brightness(.93)`).
  static const double pressBrightness = 0.93;

  /// The screen underneath drifts this far left, as a share of its width,
  /// while the next one slides in (Motion 10, "Old screen drifts left,
  /// dims", `translateX(-30%)`)…
  static const double pushUnderShift = -0.3;

  /// …and dims to this brightness (Motion 10, `brightness(.85)`).
  static const double pushUnderBrightness = 0.85;

  /// A toast starts this far below its place, as a share of its own height
  /// (Motion 12 · Hide + undo, `toastUp` from 140%).
  static const double toastDrop = 1.4;

  /// The current tab's icon bounces in from this scale (Motion 9,
  /// `nBounce` from 0.75).
  static const double tabIconFrom = 0.75;

  /// The switch knob stretches this wide while it slides (Motion 11 ·
  /// Switch, `sqA` to scaleX 1.3)…
  static const double switchKnobStretch = 1.3;

  /// …at this point of the slide (35%).
  static const double switchStretchAt = 0.35;

  /// A text field's label travels this far, as a share of its own height,
  /// as it fades from resting to floated (Motion 11 · Text field focus).
  /// It fades and travels; it never changes size.
  static const double fieldLabelTravel = 0.5;

  /// At the widest point of the loader's breath each circle has drifted
  /// this far out, in the mark's 120-unit box (Motion 3, `translateX(8px)`
  /// on the 120 viewBox)…
  static const double loaderDrift = 8;

  /// …and the lens is this much as wide…
  static const double loaderLensWide = 0.6;

  /// …and this much as tall (Motion 3, `scale(.6, .836)`).
  static const double loaderLensTall = 0.836;
}
