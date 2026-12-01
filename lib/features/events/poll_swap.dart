import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A card that holds a date poll until its host picks the day, then the
/// event: when it next loads, the "?" tile takes the date and "Vote" gives
/// way to your answer, in a plain fast crossfade (Motion 22's build notes,
/// "The Events card changes the same way"; on a friend's phone "the same
/// screen swaps with a plain fast crossfade the next time it loads").
///
/// [polling] says which face [child] is: the switch fades only when it
/// changes, never for a change within either face. A crossfade already,
/// it is the same with Reduce Motion on.
class PollSwap extends StatelessWidget {
  const PollSwap({super.key, required this.polling, required this.child});

  final bool polling;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptSwitcher(
    duration: AppDurations.durationFast,
    switchInCurve: AppEasing.easeSettle,
    switchOutCurve: AppEasing.easeSettle,
    layoutBuilder: (current, previous) => Stack(
      alignment: AlignmentDirectional.topStart,
      fit: StackFit.passthrough,
      children: [...previous, ?current],
    ),
    child: KeyedSubtree(key: ValueKey(polling), child: child),
  );
}
