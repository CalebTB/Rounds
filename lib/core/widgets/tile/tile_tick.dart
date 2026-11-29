import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/reduce_motion.dart';

/// The tick on a picked tile (Motion 19 · Tile pick, "The tick pops into
/// its corner"): an `icon-sm` check in [color] that pops in from nothing
/// on `easePop` in `durationFast` the moment the tile is [picked], and
/// goes at once when it isn't, as the board's `mPop` does.
///
/// It keeps its room while it is hidden, so picking a tile never moves
/// the words beside it. First built already picked, it is in place. With
/// Reduce Motion on nothing scales: it fades in over `durationFast`.
class TileTick extends StatefulWidget {
  const TileTick({super.key, required this.picked, required this.color});

  final bool picked;
  final Color color;

  @override
  State<TileTick> createState() => _TileTickState();
}

class _TileTickState extends State<TileTick>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: widget.picked ? 1 : 0,
  );

  @override
  void didUpdateWidget(TileTick oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.picked == oldWidget.picked) return;
    if (widget.picked) {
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
    final still = ReduceMotion.isOn(context);
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _pop,
        child: AppIcon(
          AppIcons.check,
          size: AppSizes.iconSm,
          color: widget.color,
        ),
        builder: (context, tick) {
          final curve = still ? MotionPlan.fade.curve : AppEasing.easePop;
          final t = curve.transform(_pop.value);
          return Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.scale(scale: still ? 1 : t, child: tick),
          );
        },
      ),
    );
  }
}
