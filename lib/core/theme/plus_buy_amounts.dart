import 'package:flutter/painting.dart' show Color;

import 'birthday_amounts.dart';
import 'generated/app_motion.dart';
import 'generated/app_radii.dart';
import 'generated/app_spacing.dart';

/// The amounts the Buy screen and its thank-you are drawn with and move by,
/// where no token names them (V2PlusBuy, V2PlusThanks, Motions 66 and 67;
/// plus-1 Part B). Hand-written, each named once with its board.
abstract final class PlusBuyAmounts {
  /// How far the three photos stand up over the edge of the sheet
  /// (V2PlusBuy, `margin-top: -52px`).
  static const double fanOver = 52;

  /// The middle photo's side, its white edge included (`116px`)…
  static const double fanMiddle = 116;

  /// …and each outer one's (`104px`).
  static const double fanOuter = 104;

  /// How far each photo lies over the one before it
  /// (`margin-left: -10px`).
  static const double fanLap = 10;

  /// The white edge round a photo (`padding: 5px`)…
  static const double photoEdge = 5;

  /// …which is white in the dark too, as a print's is (`#FFFFFF`).
  static const Color photoPaper = Color(0xFFFFFFFF);

  /// How far each photo is turned, left, middle and right, in turns
  /// (`rotate(-6deg)`, `2deg`, `7deg`).
  static const double turnLeft = -6 / 360;
  static const double turnMiddle = 2 / 360;
  static const double turnRight = 7 / 360;

  /// Up to this much of the phone's default text size the photos show on a
  /// phone too short for the whole screen at once. Larger text has no
  /// photos, so the list comes sooner (V2PlusBuyLarge).
  static const double fanMostText = 1.3;

  /// A phone shorter than this has no photos once the screen scrolls, so
  /// both plans still show as it opens.
  static const double fanLeastRoom = 700;

  /// A plan's round mark (`22px`)…
  static const double planMark = 22;

  /// …and the check in it (`13px`).
  static const double planCheck = 13;

  /// Beside the words of "Save 30%" (`padding: 0 6px`).
  static const double savePadding = 6;

  /// The plans while Rounds+ is being turned on (V2PlusBuying,
  /// `opacity: 0.45`).
  static const double plansWorking = 0.45;

  /// How many faces the thank-you shows before "+3" (Motion 67).
  static const int facesMost = 7;

  /// How far each face lies over the one before it (V2PlusThanks,
  /// `margin-left: -6px`)…
  static const double faceLap = 6;

  /// …and the edge round it in the ground's colour (`0 0 0 3px`).
  static const double faceEdge = 3;

  /// A face and a plan's check pop in from this scale (Motions 66 and 67,
  /// `scale(.6)`).
  static const double popFrom = 0.6;

  /// How far above its place each piece of confetti starts (Motion 67,
  /// `cy: -90`).
  static const double confettiFall = 90;

  /// How many starts the confetti falls in, `duration-stagger` apart
  /// (Motion 67's `transition-delay`, 0 to 300 ms).
  static const int confettiTurns = 6;

  /// The confetti over the thank-you's plum (V2PlusThanks), in shares of
  /// it.
  static const List<ConfettiPiece> confetti = [
    ConfettiPiece(0.05, 0.14, ConfettiShape.dot, ConfettiTint.coral, -1),
    ConfettiPiece(0.17, 0.18, ConfettiShape.bar, ConfettiTint.sunny, -0.18),
    ConfettiPiece(0.30, 0.13, ConfettiShape.square, ConfettiTint.mint, 0.64),
    ConfettiPiece(0.44, 0.18, ConfettiShape.dot, ConfettiTint.lavender, -0.53),
    ConfettiPiece(0.57, 0.12, ConfettiShape.bar, ConfettiTint.coral, 0.29),
    ConfettiPiece(0.69, 0.19, ConfettiShape.square, ConfettiTint.sunny, -0.89),
    ConfettiPiece(0.94, 0.34, ConfettiShape.dot, ConfettiTint.mint, -0.07),
    ConfettiPiece(0.66, 0.51, ConfettiShape.dot, ConfettiTint.sunny, 0.76),
    ConfettiPiece(0.77, 0.56, ConfettiShape.square, ConfettiTint.coral, -0.42),
    ConfettiPiece(0.89, 0.46, ConfettiShape.bar, ConfettiTint.lavender, 0.4),
    ConfettiPiece(0.95, 0.58, ConfettiShape.square, ConfettiTint.mint, -0.78),
    ConfettiPiece(0.88, 0.70, ConfettiShape.dot, ConfettiTint.coral, 0.04),
    ConfettiPiece(0.72, 0.76, ConfettiShape.bar, ConfettiTint.mint, 0.87),
    ConfettiPiece(
      0.80,
      0.84,
      ConfettiShape.square,
      ConfettiTint.lavender,
      -0.31,
    ),
    ConfettiPiece(0.90, 0.82, ConfettiShape.bar, ConfettiTint.sunny, 0.51),
    ConfettiPiece(0.62, 0.86, ConfettiShape.square, ConfettiTint.coral, -0.67),
  ];

  /// Under the words of the plum head, down to the edge of the sheet
  /// (V2PlusBuy, `92px` less the sheet's own `radius-xl` over it).
  static const double headUnder = fanOver + AppSpacing.space3;

  /// The sheet's round corners, over the plum.
  static const double sheetCorner = AppRadii.radiusXl;

  /// Pulled this far down and let go, in points, the screen closes; short
  /// of it, it goes back (Motion 66, "as Motion 53")…
  static const double pullCloses = 90;

  /// …or this far when flicked down…
  static const double flickCloses = 20;

  /// …faster than this, in points a second.
  static const double flickSpeed = 500;
}

/// When each step of Motion 66 · The Buy screen opens and Motion 67 ·
/// Buying, then thank you starts, from the boards' timelines.
abstract final class PlusBuyTiming {
  /// The photos fan out once the screen is on its way up.
  static const Duration fanAfter = AppDurations.durationFast;

  /// The faces start, and the phone taps, this long after Rounds+ turns
  /// on.
  static const Duration facesAfter = Duration(milliseconds: 260);

  /// Someone who bought it this recently "got it a minute ago"
  /// (V2PlusTaken).
  static const Duration justNow = Duration(minutes: 2);
}
