import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../widgets/motion/reduce_motion.dart';
import 'launch_schedule.dart';

/// Motion 1 · Launch → Welcome, as Welcome plays it: one controller runs
/// the whole motion, and each part reads its own slice
/// (`WelcomeIntroSchedule`).
///
/// With Reduce Motion on nothing moves: Welcome, mark and all, fades in
/// over the fast crossfade ([crossfade], [fade]).
class WelcomeIntro {
  WelcomeIntro(this.motion, {required this.crossfade});

  /// The controller that runs the whole motion, [length] long.
  final AnimationController motion;

  /// True when Reduce Motion is on: only [fade] plays.
  final bool crossfade;

  /// How long [motion] runs.
  static Duration length({required bool crossfade}) =>
      crossfade ? MotionPlan.fade.duration : WelcomeIntroSchedule.total;

  Duration get _total => length(crossfade: crossfade);

  Animation<double> _on(LaunchPart part) => part.on(motion, _total);

  Animation<double> _plain(LaunchPart part) => LaunchPart(
    part.start,
    part.length,
    const Interval(0, 1),
  ).on(motion, _total);

  /// Reduce Motion's crossfade, over the whole of Welcome.
  late final Animation<double> fade = CurvedAnimation(
    parent: motion,
    curve: MotionPlan.fade.curve,
  );

  /// The two small circles popping in, on their curve.
  late final Animation<double> appear = _on(WelcomeIntroSchedule.appear);

  /// The steady loading turn, then the last eased one, as one count of
  /// turns: 0 to 2.
  late final Animation<double> turn = _Sum(
    _on(WelcomeIntroSchedule.spin),
    _on(WelcomeIntroSchedule.rest),
  );

  /// The circles growing and joining, on their curve.
  late final Animation<double> join = _on(WelcomeIntroSchedule.join);

  /// The lens's pop, plain: the pop keyframes its own curve.
  late final Animation<double> lens = _plain(WelcomeIntroSchedule.lens);

  /// The squash, plain, for the same reason.
  late final Animation<double> squash = _plain(WelcomeIntroSchedule.squash);

  /// The two rings' spreads, plain.
  late final Animation<double> ringOne = _plain(WelcomeIntroSchedule.ringOne);
  late final Animation<double> ringTwo = _plain(WelcomeIntroSchedule.ringTwo);

  /// One rise for each letter of the wordmark.
  late final List<Animation<double>> letters = [
    for (var i = 0; i < AppConfig.wordmark.length; i++)
      _on(WelcomeIntroSchedule.letter(i)),
  ];

  /// The mark and the name lifting to their place.
  late final Animation<double> lift = _on(WelcomeIntroSchedule.lift);

  /// Welcome's line rising in.
  late final Animation<double> line = _on(WelcomeIntroSchedule.line);

  /// Welcome's buttons rising in.
  late final Animation<double> actions = _on(WelcomeIntroSchedule.actions);
}

/// Two animations' values added: the spin's turn then the last turn.
class _Sum extends CompoundAnimation<double> {
  _Sum(Animation<double> first, Animation<double> next)
    : super(first: first, next: next);

  @override
  double get value => first.value + next.value;
}
