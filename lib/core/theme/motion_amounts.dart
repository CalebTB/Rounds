import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';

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

  /// A list pulled to refresh drops this far, room for the refresh loader
  /// (`avatar-md`) with `space-3` above and below it (Motion 13 · Pull to
  /// refresh, `plDown` to `translateY(64px)`).
  static const double refreshDrop = AppSizes.avatarMd + AppSpacing.space3 * 2;

  /// The refresh loader's circles start this far apart, in the mark's
  /// 120-unit box, and come together (Motion 13 · Pull to refresh, `pfL`
  /// and `pfR` from `translateX(∓22px)`)…
  static const double refreshGatherApart = 22;

  /// …from this scale (`scale(.5)`)…
  static const double refreshGatherScale = 0.5;

  /// …and the lens pops in over the last part of the gathering, from this
  /// point of it (`pfLens` holds at 0 until 60%).
  static const double refreshLensFrom = 0.6;

  /// A field with a bad entry shakes once: left, right, left, right, each
  /// smaller, in points (Motion 15 · Field error + fix, `shA` at 20%, 40%,
  /// 60% and 80%: -7px, 7px, -4px, 4px).
  static const List<double> fieldShake = [-7, 7, -4, 4];

  /// The error line under a field drops in from this far above its place,
  /// in points, as it fades in (Motion 15 · Field error + fix, `helpIn`
  /// from `translateY(-6px)`).
  static const double fieldErrorDrop = 6;

  /// Copy's "Copied" rises in from this far below its place, in points
  /// (Motion 12 · Copy invite link, `kRise` from `translateY(10px)`).
  static const double copiedRise = 10;

  /// One pulse of the skeleton takes this many breaths of the loader
  /// (MvpHomeLoading, `rSk calc(var(--duration-loader) * 1.5)`)…
  static const double skeletonPulseBreaths = 1.5;

  /// …and at its middle the blocks fade to this opacity and back to full
  /// (`rSk` at 50%, `opacity: .45`; Loading README, "pulsing between full
  /// and 45% opacity").
  static const double skeletonPulseLow = 0.45;

  /// A first answer's plum pops in from this scale (Motion 5 · RSVP pick,
  /// `mPopIn` from `scale(.85)`).
  static const double choicePopFrom = 0.85;

  /// As an event card grows into its page, the screen behind it sinks back
  /// to this scale… (Motion 14 · Card to event page, `listScale`,
  /// `scale(.94)`)
  static const double cardOpenSinkScale = 0.94;

  /// …and dims to this brightness (`listDim`, `brightness(.92)`).
  static const double cardOpenSinkBrightness = 0.92;
}
