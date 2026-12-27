import 'generated/app_spacing.dart';

/// The amounts the open photo moves by (the "Rounds · Photos" canvas,
/// Motion 53 · A photo opens and Motion 55 · Save, menu and remove;
/// photos-1, Part C). Hand-written, each named once with its board.
abstract final class PhotoOpenAmounts {
  /// Between one photo and the next as a swipe slides them (Motion 53,
  /// the track's `-406 * i` on the 390 board: `space-4`).
  static const double pageGap = AppSpacing.space4;

  /// How far a double tap zooms in (Motion 53, Zoom, `2.2`)…
  static const double tapZoom = 2.2;

  /// …and how far a pinch can. No board draws it: as the phone's own
  /// photos go.
  static const double pinchMost = 4;

  /// Past this much zoom the photo counts as zoomed in: the controls stay
  /// away and a drag moves the photo, not the page.
  static const double zoomedPast = 1.01;

  /// Pulled down, the photo gets smaller by up to this share of its size
  /// (Motion 53, `k = 1 - 0.55 * (1 - exp(-d / 420))`)…
  static const double pullShrink = 0.55;

  /// …nearing it over this share of the screen's height (`420` on the
  /// board's 844), while the dark ground clears over the same distance…
  static const double pullReach = 420 / 844;

  /// …down to this much of it (`Math.max(0.15, 1 - d / 420)`).
  static const double pullDimLeast = 0.15;

  /// Pushed up instead, the photo follows by this share (`dy * 0.3`).
  static const double pullUpShare = 0.3;

  /// Let go this far down, in points, the photo carries on to its tile
  /// (`dy > 90`)…
  static const double pullCloses = 90;

  /// …or this far when flicked down (`dy > 20`)…
  static const double flickCloses = 20;

  /// …faster than this, in points a second (`vy > 0.5` a millisecond).
  static const double flickSpeed = 500;

  /// Let go, the photo keeps its speed and direction: the curve to its
  /// tile first heads this share of the move's length the way the finger
  /// was going (`v * ms / 3`)…
  static const double landCarry = 1 / 3;

  /// …by at most this many points each way (`cap`, 160).
  static const double landCarryMost = 160;

  /// The move to the tile starts at speed and eases in: at share `t` of
  /// its time it is `1.5t − 0.5t³` of the way (`u`).
  static double landEase(double t) => 1.5 * t - 0.5 * t * t * t;

  /// The dark ground is clear this much sooner than the photo lands
  /// (`1 - u * 1.25`).
  static const double landDimRate = 1.25;

  /// A removed photo shrinks to this scale as it fades (Motion 55,
  /// `ps: 0.6`).
  static const double removedScale = 0.6;

  /// Save's check pops in from this scale (Motion 55, `mPop` from
  /// `scale(.6)`).
  static const double checkPopFrom = 0.6;
}
