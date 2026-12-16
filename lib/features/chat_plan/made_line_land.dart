import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'plan_landings.dart';

/// The grey line's part of Motion 45 · A plan lands in the chat, on the
/// phone that made it ([own], once `PlanLandings.land` names [sourceId]).
/// A line with no message ([sourceId] null) shows as any arriving row.
/// While the thread opens its room under the message (Motion 21's growth,
/// `ChatArrival`, Settle in `durationBase`), the line waits; then it rises
/// `space-2` into its row as it fades in (Settle, `durationFast`). Its
/// message glows meanwhile (`PlanLandGlow`).
///
/// With Reduce Motion on it fades in over `durationFast`, nothing moving.
/// Friends' phones show it as any arriving row (Motion 21).
class MadeLineLand extends ConsumerStatefulWidget {
  const MadeLineLand({
    super.key,
    required this.sourceId,
    required this.own,
    required this.child,
  });

  final String? sourceId;
  final bool own;
  final Widget child;

  @override
  ConsumerState<MadeLineLand> createState() => _MadeLineLandState();
}

class _MadeLineLandState extends ConsumerState<MadeLineLand>
    with SingleTickerProviderStateMixin {
  late final PlanLandings _landings = ref.read(planLandingsProvider);

  /// The wait, then the rise: `durationBase` and `durationFast`.
  late final AnimationController _run = AnimationController(
    vsync: this,
    duration: AppDurations.durationBase + AppDurations.durationFast,
    animationBehavior: ReduceMotion.behavior,
    value: 1,
  );

  static final double _waits =
      AppDurations.durationBase.inMicroseconds /
      (AppDurations.durationBase + AppDurations.durationFast).inMicroseconds;

  late final Animation<double> _rise = _run.drive(
    CurveTween(curve: Interval(_waits, 1, curve: AppEasing.easeSettle)),
  );

  bool _still = false;

  @override
  void initState() {
    super.initState();
    _landings.addListener(_heard);
    _heard();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = ReduceMotion.isOn(context);
  }

  @override
  void dispose() {
    _landings.removeListener(_heard);
    _run.dispose();
    super.dispose();
  }

  /// A landing was heard: this line lands, once.
  void _heard() {
    final sourceId = widget.sourceId;
    if (!widget.own || sourceId == null || !_landings.takeLine(sourceId)) {
      return;
    }
    _run.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _run,
    child: widget.child,
    builder: (context, child) {
      if (_still) {
        // The fast crossfade, from the start.
        final fade = (_run.value * (1 / (1 - _waits))).clamp(0.0, 1.0);
        return Opacity(opacity: _run.isCompleted ? 1 : fade, child: child);
      }
      final rise = _rise.value.clamp(0.0, 1.0);
      return Opacity(
        opacity: rise,
        child: Transform.translate(
          offset: Offset(0, AppSpacing.space2 * (1 - rise)),
          child: child,
        ),
      );
    },
  );
}
