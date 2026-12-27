import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../motion/reduce_motion.dart';

/// The tick on a picked tile (Motion 19 · Tile pick; the board's caption
/// is "The tick pops into its corner", and since menus-1 a Repeats box's
/// tick ends its title's row): an `icon-sm` check in [color] that pops in
/// from nothing on `easePop` in `durationFast` the moment the tile is
/// [picked], and goes at once when it isn't, as the board's `mPop` does.
///
/// By default it keeps its room while it is hidden, so picking a tile
/// never moves the words beside it. With [keepsRoom] false it takes no
/// room while hidden, its room ([gap] after it included) opening as it
/// pops in, so the words of an unpicked tile sit in the middle as the
/// board draws them (Settings' reminder times; Caleb, Dec 5).
///
/// First built already picked, it is in place. With Reduce Motion on
/// nothing scales or slides: it fades in over `durationFast`, its room
/// there at once.
class TileTick extends StatefulWidget {
  const TileTick({
    super.key,
    required this.picked,
    required this.color,
    this.keepsRoom = true,
    this.gap = 0,
  });

  final bool picked;
  final Color color;

  /// Whether the tick holds its room while hidden.
  final bool keepsRoom;

  /// Space after the tick, folded away with it when [keepsRoom] is false.
  final double gap;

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
          final Widget shown = Padding(
            padding: EdgeInsetsDirectional.only(end: widget.gap),
            child: Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.scale(scale: still ? 1 : t, child: tick),
            ),
          );
          if (widget.keepsRoom) return shown;
          final room = still ? (widget.picked ? 1.0 : 0.0) : t.clamp(0.0, 1.0);
          return ClipRect(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              widthFactor: room,
              child: shown,
            ),
          );
        },
      ),
    );
  }
}
