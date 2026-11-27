// GENERATED from design/tokens.json by tool/generate_theme.dart.
// Do not edit. Change the token, then run: dart run tool/generate_theme.dart

import 'package:flutter/animation.dart';

/// The easing curves. Nothing moves on any other.
abstract final class AppEasing {
  /// Things that arrive or confirm: a chip landing, a check, the switch knob.
  static const Cubic easePop = Cubic(0.34, 1.56, 0.64, 1);

  /// Things that travel across the screen: the date tile opening an event, the
  /// launch mark.
  static const Cubic easeGlide = Cubic(0.65, 0, 0.35, 1);

  /// Content rising into place: lists, sheets, a page title.
  static const Cubic easeSettle = Cubic(0.2, 0.8, 0.2, 1);
}

/// The durations. Nothing moves for any other length of time.
abstract final class AppDurations {
  /// Press-down to 0.95 scale on anything tappable.
  static const Duration durationPress = Duration(milliseconds: 90);

  /// Colour and opacity changes, small confirmations.
  static const Duration durationFast = Duration(milliseconds: 200);

  /// Screen transitions, sheets, a card opening.
  static const Duration durationBase = Duration(milliseconds: 450);

  /// Brand moments only: launch, a settled debt.
  static const Duration durationSlow = Duration(milliseconds: 700);

  /// Delay between items rising in a list (40 to 60ms).
  static const Duration durationStagger = Duration(milliseconds: 60);

  /// One breath of the circles loader.
  static const Duration durationLoader = Duration(milliseconds: 900);
}
