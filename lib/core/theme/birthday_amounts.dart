import 'generated/app_motion.dart';
import 'generated/app_sizes.dart';
import 'generated/app_spacing.dart';

/// The amounts the birthday card is drawn with, where no token names them
/// (V2BdayEnvelope, V2BdayCardOpen, Motion 49).
///
/// Hand-written, each named once with the board it comes from, as
/// `TourAmounts` is (bday-1 plan, Part G). Part D added the envelope's,
/// the confetti's and Motion 49's (`CardArrivesTiming`).
abstract final class BirthdayAmounts {
  /// The least height of the envelope's picture in the window. The picture
  /// is 4:3 (V2BdayEnvelope, `aspect-ratio: 4 / 3`), 208 tall in the
  /// board's window; on a narrower phone it keeps this much, so the
  /// envelope and its name still fit (Part D).
  static const double envelopeMinHeight = 160;

  /// How many pieces of confetti fall over the card's greeting
  /// (V2BdayCardOpen and V2BdayCardThanks: sixteen, each turned by a share
  /// of `confetti-turn`).
  static const int confettiCount = 16;

  /// The envelope's picture, width to height (`aspect-ratio: 4 / 3`).
  static const double envelopePictureAspect = 4 / 3;

  /// The envelope inside it, as a share of its width
  /// (`width: 72%`)…
  static const double envelopeWidthShare = 0.72;

  /// …and its own shape, width to height (`aspect-ratio: 3 / 2`).
  static const double envelopeAspect = 3 / 2;

  /// The lavender flap over the envelope's top, as a share of its height
  /// (`height: 62%`), its point where the seal sits (`top: 62%`).
  static const double flapShare = 0.62;

  /// The plum fold over the envelope's bottom, as a share of its height
  /// (`height: 58%`)…
  static const double foldShare = 0.58;

  /// …rising to its point this far down that fold (`50% 18%`)…
  static const double foldPointShare = 0.18;

  /// …drawn at this opacity over the envelope (`opacity: 0.85`).
  static const double foldOpacity = 0.85;

  /// The envelope's front, round the letter: its V comes down to this
  /// share of the envelope's height (Motion 49,
  /// `polygon(0 0, 50% 55%, 100% 0, …)`).
  static const double pocketPointShare = 0.55;

  /// The plum ring round the seal (`box-shadow: 0 0 0 3px var(--plum)`).
  static const double sealRing = 3;

  /// The letter inside the envelope, inset from each side by this share
  /// (Motion 49, `left: 8%; right: 8%; top: 8%; bottom: 8%`)…
  static const double letterInsetShare = 0.08;

  /// …and its three lines, as shares of its width (`70%`, `50%`, `60%`).
  static const List<double> letterLineShares = [0.7, 0.5, 0.6];

  /// As the flap lifts, the letter peeks out by this share of its own
  /// height (Motion 49, `ePeek`: `translate: 0 -45%`).
  static const double letterPeekShare = 0.45;

  /// The flaps turn about their edge as seen from this far away, in points
  /// (Motion 49, `perspective(600px)`).
  static const double flapPerspective = 600;

  /// A bar of confetti round the envelope (`width: 3px`)…
  static const double envelopeBarWidth = 3;

  /// …with its ends rounded this much (`border-radius: 2px`).
  static const double envelopeBarRadius = 2;

  /// The ring that spreads from Open it as it is tapped (Motion 49,
  /// `xRing`: an `avatar-lg` circle from `scale(.2)` and `opacity: .5`).
  static const double tapRingSize = AppSizes.avatarLg;
  static const double tapRingFrom = 0.2;
  static const double tapRingOpacity = 0.5;

  /// The confetti over the greeting falls in from this far above
  /// (Motion 49, `cFall`: `calc(var(--avatar-lg) * -3)`).
  static const double confettiFall = AppSizes.avatarLg * 3;

  /// The plum card comes up from this far below (Motion 49, `xUp`)…
  static const double cardRise = AppSpacing.space3;

  /// …and its greeting and each note from this far (`cUp`).
  static const double noteRise = AppSpacing.space4;

  /// The right column of notes starts this far below the left
  /// (V2BdayCardOpen, `margin-top: var(--space-6)`).
  static const double notesStagger = AppSpacing.space6;

  /// The card's plum top stays put over its scrolling notes while it takes
  /// at most this share of the screen; at the largest text sizes, where it
  /// would take more, the whole card scrolls instead, so every note can be
  /// reached (no board draws it; Part D).
  static const double cardHeroMostShare = 0.6;

  /// The envelope wobbles a turn of `tilt-lg` back at this share of its
  /// wobble, forward at the next, and is still at the end (Motion 49,
  /// `eWob`: 30% and 65%).
  static const double wobbleBackAt = 0.3;
  static const double wobbleForwardAt = 0.65;

  /// The sixteen pieces of confetti over the card's greeting, in the order
  /// V2BdayCardOpen draws them.
  static const List<ConfettiPiece> cardConfetti = [
    ConfettiPiece(0.06, 0.19, ConfettiShape.dot, ConfettiTint.coral, -1),
    ConfettiPiece(0.18, 0.24, ConfettiShape.bar, ConfettiTint.sunny, -0.18),
    ConfettiPiece(0.31, 0.17, ConfettiShape.square, ConfettiTint.mint, 0.64),
    ConfettiPiece(0.44, 0.23, ConfettiShape.dot, ConfettiTint.lavender, -0.53),
    ConfettiPiece(0.57, 0.18, ConfettiShape.bar, ConfettiTint.coral, 0.29),
    ConfettiPiece(0.69, 0.25, ConfettiShape.square, ConfettiTint.sunny, -0.89),
    ConfettiPiece(0.76, 0.31, ConfettiShape.dot, ConfettiTint.mint, -0.07),
    ConfettiPiece(0.62, 0.42, ConfettiShape.dot, ConfettiTint.sunny, 0.76),
    ConfettiPiece(0.74, 0.47, ConfettiShape.square, ConfettiTint.coral, -0.42),
    ConfettiPiece(0.86, 0.40, ConfettiShape.bar, ConfettiTint.lavender, 0.4),
    ConfettiPiece(0.92, 0.52, ConfettiShape.square, ConfettiTint.mint, -0.78),
    ConfettiPiece(0.90, 0.64, ConfettiShape.dot, ConfettiTint.coral, 0.04),
    ConfettiPiece(0.56, 0.77, ConfettiShape.bar, ConfettiTint.mint, 0.87),
    ConfettiPiece(
      0.68,
      0.83,
      ConfettiShape.square,
      ConfettiTint.lavender,
      -0.31,
    ),
    ConfettiPiece(0.80, 0.75, ConfettiShape.bar, ConfettiTint.sunny, 0.51),
    ConfettiPiece(0.90, 0.86, ConfettiShape.square, ConfettiTint.coral, -0.67),
  ];

  /// The six pieces round the envelope in its picture (V2BdayEnvelope),
  /// the bars turned by the whole `confetti-turn`.
  static const List<ConfettiPiece> envelopeConfetti = [
    ConfettiPiece(0.12, 0.14, ConfettiShape.dot, ConfettiTint.coral, 0),
    ConfettiPiece(0.84, 0.18, ConfettiShape.thinBar, ConfettiTint.sunny, 1),
    ConfettiPiece(0.20, 0.78, ConfettiShape.thinBar, ConfettiTint.mint, 1),
    ConfettiPiece(0.88, 0.72, ConfettiShape.dot, ConfettiTint.lavender, 0),
    ConfettiPiece(0.50, 0.08, ConfettiShape.thinBar, ConfettiTint.coral, 1),
    ConfettiPiece(0.08, 0.46, ConfettiShape.dot, ConfettiTint.sunny, 0),
  ];
}

/// A piece of confetti: where its top left corner sits, as shares of the
/// room it falls in, its shape and colour, and its turn as a share of
/// `confetti-turn`.
class ConfettiPiece {
  const ConfettiPiece(this.left, this.top, this.shape, this.tint, this.turn);

  final double left;
  final double top;
  final ConfettiShape shape;
  final ConfettiTint tint;
  final double turn;
}

/// A piece's shape: a `space-2` dot, a `space-2` square with corners of
/// half `space-1`, a `space-1` by `space-4` bar, or the envelope's thinner
/// bar ([BirthdayAmounts.envelopeBarWidth] by `space-4`).
enum ConfettiShape { dot, square, bar, thinBar }

/// A piece's colour, one of the four the boards use.
enum ConfettiTint { coral, sunny, mint, lavender }

/// When each step of Motion 49 · The card arrives and opens starts and how
/// long it runs, from the board's timeline (`MotionCardArrives`).
///
/// The window rises as the Window does (`AppWindowRoute`, `duration-base`);
/// [wobbleAfter] is counted from the start of that rise, and the rest from
/// the tap on Open it (at 1600 ms on the board).
abstract final class CardArrivesTiming {
  /// The envelope wobbles once, a beat after the window has risen (board:
  /// the rise at 450 ms, the wobble at 1000 ms), over `duration-base` on
  /// `ease-glide`.
  static const Duration wobbleAfter = Duration(milliseconds: 550);

  /// From the tap: the ring spreads at once, over `duration-fast`.
  static const Duration ringAt = Duration.zero;

  /// The seal fades over `duration-fast` as the flap starts to lift…
  static const Duration sealAt = Duration(milliseconds: 90);

  /// …the flap turns down flat over this long on `ease-glide`…
  static const Duration flapAt = Duration(milliseconds: 90);
  static const Duration flapTurn = Duration(milliseconds: 325);

  /// …then the back flap turns up behind the card as long on
  /// `ease-settle`…
  static const Duration backFlapAt = Duration(milliseconds: 415);

  /// …and the letter peeks out, over `duration-base`.
  static const Duration peekAt = Duration(milliseconds: 550);

  /// The window fades over `duration-fast` as the plum card comes up over
  /// `duration-base`.
  static const Duration cardAt = Duration(milliseconds: 1000);

  /// The confetti falls in over [confettiRun] as the greeting rises over
  /// `duration-base`.
  static const Duration confettiAt = Duration(milliseconds: 1150);
  static const Duration confettiRun = Duration(milliseconds: 940);

  /// The notes sheet slides up over `duration-base`.
  static const Duration sheetAt = Duration(milliseconds: 1350);

  /// The first note lands over `duration-base`, the next [noteGap] later.
  static const Duration notesAt = Duration(milliseconds: 1600);
  static const Duration noteGap = Duration(milliseconds: 90);

  /// Only this many notes land in turn, the board's seven; any after land
  /// with the last of them, so a long card doesn't keep landing.
  static const int notesInTurn = 7;

  /// The window's rise and the card's steps, as the tokens time them.
  static const Duration rise = AppDurations.durationBase;
  static const Duration step = AppDurations.durationBase;
  static const Duration fade = AppDurations.durationFast;
}
