import 'package:flutter/animation.dart';

import '../theme/theme.dart';

/// One part of a launch motion: when it starts and how long it runs, both
/// counted from the motion's start, and the curve it runs on.
class LaunchPart {
  const LaunchPart(this.start, this.length, this.curve);

  final Duration start;
  final Duration length;
  final Curve curve;

  Duration get end => start + length;

  /// This part as an animation from 0 to 1 on [motion], a controller that
  /// runs the whole motion, [total] long.
  Animation<double> on(Animation<double> motion, Duration total) {
    final from = start.inMicroseconds / total.inMicroseconds;
    final to = end.inMicroseconds / total.inMicroseconds;
    return CurvedAnimation(
      parent: motion,
      curve: Interval(from, to, curve: curve),
    );
  }
}

/// When each part of Motion 1 · Launch → Welcome plays, in tokens.
///
/// The board's own lengths (design/motion/MotionLaunch.dc.html) are
/// between tokens; each is the nearest the tokens make, in the board's
/// order and overlap: circles meet, the overlap pops, the mark squashes
/// and rings spread, the name rises letter by letter, the logo lifts, and
/// Welcome's line and buttons rise in under it.
abstract final class WelcomeIntroSchedule {
  static const Duration _stagger = AppDurations.durationStagger;
  static const Duration _fast = AppDurations.durationFast;
  static const Duration _base = AppDurations.durationBase;
  static const Duration _slow = AppDurations.durationSlow;

  /// Frame 0 is plain plum, as the phone's launch screen; the circles come
  /// in a beat later (board: at 100ms, for 550ms).
  static const circles = LaunchPart(_stagger, _base, AppEasing.easePop);

  /// The overlap pops as the circles land (board: 600ms, for 350ms).
  static final lens = LaunchPart(
    circles.end - _stagger,
    _fast + _stagger * 2,
    AppEasing.easePop,
  );

  /// The mark squashes and springs back (board: 850ms, for 450ms).
  static final squash = LaunchPart(
    lens.start + _fast,
    _base,
    AppEasing.easeGlide,
  );

  /// The first ring, `on-plum-muted`, spreads from behind the mark
  /// (board: 850ms, for 1100ms)…
  static final ringOne = LaunchPart(
    squash.start,
    _slow + _base,
    AppEasing.easeSettle,
  );

  /// …and the coral one a moment later (board: 1000ms).
  static final ringTwo = LaunchPart(
    ringOne.start + _stagger * 2,
    ringOne.length,
    AppEasing.easeSettle,
  );

  /// Letter [index] of the name rises, one `durationStagger` after the
  /// last (board: from 1050ms, 50ms apart, each for 450ms).
  static LaunchPart letter(int index) => LaunchPart(
    squash.start + _fast + _stagger * index,
    _base,
    AppEasing.easeSettle,
  );

  /// The mark and the name lift out of the middle to Welcome's place
  /// (board: 2100ms, for 700ms).
  static final lift = LaunchPart(
    letter(0).start + _slow + _base,
    _slow,
    AppEasing.easeGlide,
  );

  /// Welcome's line rises in halfway through the lift (board: 2450ms, for
  /// 500ms)…
  static final line = LaunchPart(
    lift.start + _slow * 0.5,
    _base,
    AppEasing.easeSettle,
  );

  /// …and its buttons after it (board: from 2600ms).
  static final actions = LaunchPart(
    line.start + _stagger * 2,
    _base,
    AppEasing.easeSettle,
  );

  /// The whole motion, until the buttons are in.
  static final Duration total = actions.end;
}

/// When each part of Motion 2 · Launch → Home plays, in tokens
/// (design/motion/MotionReturn.dc.html).
///
/// The circles meet and the overlap pops; then, once Home is ready, the
/// mark flies up onto the top bar's mark while the plum fades out over
/// Home. Until Home is ready, the mark breathes as the loader.
abstract final class ReturnSchedule {
  static const Duration _stagger = AppDurations.durationStagger;
  static const Duration _fast = AppDurations.durationFast;
  static const Duration _base = AppDurations.durationBase;

  /// The circles meet (board: 50ms, for 500ms).
  static const circles = LaunchPart(Duration.zero, _base, AppEasing.easePop);

  /// The overlap pops (board: 400ms, for 300ms).
  static final lens = LaunchPart(
    circles.end - _stagger,
    _fast + _stagger * 2,
    AppEasing.easePop,
  );

  /// The gathering: the circles meet and the overlap pops, a beat before
  /// the flight may start (board: the flight at 800ms).
  static final Duration gather = lens.end + _stagger;

  /// The mark flies to the top bar and takes Home's colours (board: 600ms,
  /// on the launch mark's curve; the tokens give the launch
  /// `durationSlow`).
  static const flight = LaunchPart(
    Duration.zero,
    AppDurations.durationSlow,
    AppEasing.easeGlide,
  );

  /// The plum fades out over Home as the flight starts (board: 500ms,
  /// ease-out).
  static const veil = LaunchPart(Duration.zero, _base, AppEasing.easeSettle);

  /// The longest the launch frame holds while the setup gate looks the
  /// person up: then whatever is there shows, with its own loading or
  /// error state (Loading README's 10 seconds).
  static const Duration holdAtMost = LoadingTiming.giveUpAfter;
}
