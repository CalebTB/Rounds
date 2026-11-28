import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A step's circle on Home (MvpHomeNew, MvpHomeNewJoined), `avatar-sm` and
/// round: its number in `label`, on `plum` when it is the step to do now
/// and on `fill` while an earlier step is still open; or, once the step is
/// done, a `mint` check that a screen reader hears as its done label.
///
/// The number is decoration: the step's title says what it is. At very
/// large text sizes it shrinks to fit the circle rather than spill.
class StepMarker extends StatelessWidget {
  /// Step [number]; [current] when it is the step to do now.
  const StepMarker.number(int this.number, {super.key, required this.current})
    : doneLabel = null;

  /// A done step, heard as [doneLabel] ("Done").
  const StepMarker.done({super.key, required String this.doneLabel})
    : number = null,
      current = false;

  final int? number;
  final bool current;
  final String? doneLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = doneLabel;
    final Color ground;
    final Widget inside;
    if (done != null) {
      ground = c.mint;
      inside = AppIcon(
        AppIcons.check,
        color: c.onMint,
        size: AppSizes.iconSm,
        semanticLabel: done,
      );
    } else {
      ground = current ? c.plum : c.fill;
      inside = ExcludeSemantics(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$number',
            style: AppTextStyles.label.copyWith(
              color: current ? c.onPlum : c.text,
            ),
          ),
        ),
      );
    }
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.avatarSm),
      child: DecoratedBox(
        decoration: BoxDecoration(color: ground, shape: BoxShape.circle),
        child: Center(child: inside),
      ),
    );
  }
}
