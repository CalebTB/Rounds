import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// New group's words that change once the group is made (Motion 28): the
/// heading, the line under the list and the button crossfade over the
/// fast duration, as the board's pill, title and heading do. [value]
/// tells one face from the next. Nothing moves or scales, so Reduce
/// Motion's crossfade is the same.
class RoundCrossfade extends StatelessWidget {
  const RoundCrossfade({super.key, required this.value, required this.child});

  final Object value;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final fade = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return KeptSwitcher(
      duration: fade.duration,
      switchInCurve: fade.curve,
      switchOutCurve: fade.curve,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      child: KeyedSubtree(key: ValueKey(value), child: child),
    );
  }
}
