// GENERATED from design/tokens.json by tool/generate_theme.dart.
// Do not edit. Change the token, then run: dart run tool/generate_theme.dart

import 'dart:math' as math;

/// The angles, in radians. Nothing turns by any other amount.
abstract final class AppAngles {
  /// A note on the birthday card, turned slightly; the next note turns the
  /// other way.
  static const double tiltSm = 1 * math.pi / 180;

  /// A note on the birthday card, a little more.
  static const double tiltMd = 1.5 * math.pi / 180;

  /// A note on the birthday card, the most a note ever turns.
  static const double tiltLg = 2 * math.pi / 180;

  /// The turn a piece of confetti starts from as it falls.
  static const double confettiTurn = 45 * math.pi / 180;
}
