import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/reduce_motion.dart';

/// How long one pulse of the skeleton takes: one and a half breaths of the
/// loader (MvpHomeLoading, `rSk calc(var(--duration-loader) * 1.5)`).
final Duration skeletonPulseLength =
    AppDurations.durationLoader * MotionAmounts.skeletonPulseBreaths;

/// The skeleton's opacity at [time] on the app's frame clock: full as each
/// pulse starts, `skeletonPulseLow` halfway through, full again at its end,
/// easing in and out each way (MvpHomeLoading, `rSk`, `0%,100%{opacity:1}
/// 50%{opacity:.45}` on `ease-in-out`; the token for slow in, slow out is
/// `easeGlide`, as the loader's breath has it).
///
/// It reads the frame clock, not the time a block appeared, so every block
/// on the screen is at the same point of the pulse: they pulse together,
/// whenever each one was built.
double skeletonPulseOpacityAt(Duration time) {
  final length = skeletonPulseLength.inMicroseconds;
  final phase = (time.inMicroseconds % length) / length;
  // 0 at the ends of the pulse, 1 at its middle.
  final depth = phase < 0.5 ? phase * 2 : (1 - phase) * 2;
  return 1 -
      (1 - MotionAmounts.skeletonPulseLow) *
          AppEasing.easeGlide.transform(depth);
}

/// Pulses [child], a skeleton block, between full and 45% opacity (Loading
/// README, Skeleton), in step with every other block.
///
/// With Reduce Motion on it holds still at full opacity, as the board's
/// `prefers-reduced-motion` turns the animation off. Off screen, under
/// another route, it stops with the route's other tickers.
///
/// A pulse never settles, so a test that shows a skeleton pumps fixed
/// durations, or turns Reduce Motion on before it settles.
class SkeletonPulse extends StatefulWidget {
  const SkeletonPulse({super.key, required this.child});

  final Widget child;

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _opacity.value = _now());
  final _PulseOpacity _opacity = _PulseOpacity();

  /// Where the pulse is on this frame; full opacity outside a frame, until
  /// the first tick puts it in step.
  static double _now() {
    final frames = SchedulerBinding.instance;
    if (frames.schedulerPhase == SchedulerPhase.idle) return 1;
    return skeletonPulseOpacityAt(frames.currentFrameTimeStamp);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ReduceMotion.isOn(context)) {
      _ticker.stop();
      _opacity.value = 1;
    } else if (!_ticker.isActive) {
      _opacity.value = _now();
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _opacity.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _opacity, child: widget.child);
  }
}

/// The pulse's opacity, set by the ticker from the frame clock rather than
/// run by a controller from when it started.
class _PulseOpacity extends Animation<double>
    with
        AnimationEagerListenerMixin,
        AnimationLocalListenersMixin,
        AnimationLocalStatusListenersMixin {
  double _value = 1;

  @override
  double get value => _value;

  set value(double next) {
    if (next == _value) return;
    _value = next;
    notifyListeners();
  }

  @override
  AnimationStatus get status => AnimationStatus.forward;

  @override
  void dispose() {
    clearListeners();
    clearStatusListeners();
    super.dispose();
  }
}
