import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import 'activity_end.dart';

/// An Activity row's chip (`ActivityEnd`), which lands afresh when it
/// changes: once the last share on a cost is paid, "Paid" pops in where
/// "You owe $18" was (Motion 6's Activity, `m-pop`): its pill grows from
/// nothing on `easePop` in `durationFast` while its words fade in at full
/// size (`AppChip.landing`).
///
/// A chip wider than the whole line shrinks to fit, as a word too wide
/// for its line does (`OneWordFits`).
///
/// Nothing moves on the first build. With Reduce Motion on, the old chip
/// crossfades to the new one in `durationFast` (`TickIn`).
class ActivityChip extends StatefulWidget {
  const ActivityChip({super.key, required this.end});

  final ActivityEnd end;

  @override
  State<ActivityChip> createState() => _ActivityChipState();
}

class _ActivityChipState extends State<ActivityChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: AppDurations.durationFast,
    animationBehavior: ReduceMotion.behavior,
    value: 1,
  );

  @override
  void didUpdateWidget(ActivityChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.end != widget.end && !ReduceMotion.isOn(context)) {
      _pop.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final end = widget.end;
    final still = ReduceMotion.isOn(context);
    final chip = AppChip(
      label: end.label,
      tone: end.tone,
      compact: true,
      showCheck: end.check,
      landing: still ? null : _pop,
    );
    // A chip never wraps (Chip README): one wider than the whole line, as
    // "You owe $4,115.22" is at the largest text on a small phone, shrinks
    // to fit rather than run off the row.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: still ? TickIn(value: end, child: chip) : chip,
    );
  }
}
