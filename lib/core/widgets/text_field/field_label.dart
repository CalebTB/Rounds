import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../motion/kept_animations.dart';
import '../motion/reduce_motion.dart';

/// One face of a text field's label: the resting one in the middle, or the
/// floated one at the top.
///
/// The board floats the label by scaling it; text never changes size in a
/// motion, so the field shows two faces at their own sizes and crossfades
/// them. The face that leaves travels towards where the other one is, on
/// `easeSettle` in `durationFast` (Motion 11 · Text field focus). With
/// Reduce Motion on they only fade.
class FieldLabelFace extends StatelessWidget {
  const FieldLabelFace({
    super.key,
    required this.text,
    required this.style,
    required this.shown,
    required this.hiddenOffset,
  });

  final String text;
  final TextStyle style;
  final bool shown;

  /// Where the face rests while hidden, as a share of its own size.
  final Offset hiddenOffset;

  @override
  Widget build(BuildContext context) {
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easeSettle,
    );
    return IgnorePointer(
      child: ExcludeSemantics(
        excluding: !shown,
        child: KeptSlide(
          offset: shown || !plan.moves ? Offset.zero : hiddenOffset,
          duration: plan.duration,
          curve: plan.curve,
          child: KeptOpacity(
            opacity: shown ? 1 : 0,
            duration: plan.duration,
            curve: plan.curve,
            child: Text(text, style: style),
          ),
        ),
      ),
    );
  }
}
