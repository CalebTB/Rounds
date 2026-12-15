import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The tick that pops on a tile's corner once its person is nudged
/// (Motion 32 · Nudge all, "A tick pops on each tile, one stagger apart,
/// top to bottom. The tick is a shape, so it may pop."): a `mint` badge
/// with an `on-mint` check inside a 2px `bg` ring.
///
/// When [shown] turns on it waits [after], then pops from nothing on
/// `easePop` in `durationFast`. First built shown, it is in place. With
/// Reduce Motion on every tick fades in over `durationFast` at once, with
/// Nudge all's button, and nothing scales.
class NudgedTick extends StatefulWidget {
  const NudgedTick({
    super.key,
    required this.shown,
    this.after = Duration.zero,
  });

  final bool shown;

  /// How long after [shown] turns on it pops: its place in the stagger.
  final Duration after;

  @override
  State<NudgedTick> createState() => _NudgedTickState();
}

class _NudgedTickState extends State<NudgedTick>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: widget.after + AppDurations.durationFast,
    value: widget.shown ? 1 : 0,
  );

  @override
  void didUpdateWidget(NudgedTick oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.shown == oldWidget.shown) return;
    _pop.duration = widget.after + AppDurations.durationFast;
    if (widget.shown) {
      _pop.forward(from: 0);
    } else {
      _pop.value = 0;
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = ReduceMotion.isOn(context);
    final total = _pop.duration!.inMicroseconds;
    final wait = widget.after.inMicroseconds / total;
    // The wait, then the pop. With Reduce Motion every tick fades at once,
    // with the button, over the first `durationFast` of the run.
    final curve = still
        ? Interval(0, 1 - wait, curve: MotionPlan.fade.curve)
        : Interval(wait, 1, curve: AppEasing.easePop);
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: c.mint,
        shape: BoxShape.circle,
        border: Border.all(
          color: c.bg,
          width: Hairlines.ring,
          strokeAlign: BorderSide.strokeAlignOutside,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(NudgeAmounts.tickPad),
        child: AppIcon(
          AppIcons.check,
          size: NudgeAmounts.tickIcon,
          color: c.onMint,
        ),
      ),
    );
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _pop,
        child: badge,
        builder: (context, badge) {
          final t = curve.transform(_pop.value);
          if (t <= 0) return const SizedBox.shrink();
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.scale(scale: still ? 1 : t, child: badge),
          );
        },
      ),
    );
  }
}
