import 'package:material_ui/material_ui.dart';

import '../../../core/theme/event_cover_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// Over the photo picked as a cover, edge to edge (V2CoverPick): a plum
/// ring round it with a white line inside, and a tick on a plum disc in
/// its corner. They fade in as it is [picked], and out as another is.
class CoverPickMark extends StatelessWidget {
  const CoverPickMark({super.key, required this.picked});

  final bool picked;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const plan = MotionPlan.fade;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: KeptTween<double>(
          tween: Tween(end: picked ? 1 : 0),
          duration: plan.duration,
          curve: plan.curve,
          builder: (context, shown, child) => shown <= 0
              ? const SizedBox.shrink()
              : Opacity(opacity: shown.clamp(0.0, 1.0), child: child),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(
                color: c.plum,
                width: EventCoverAmounts.pickedRing,
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(EventCoverAmounts.pickedRing),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: c.onPlum,
                    width: EventCoverAmounts.pickedRingInner,
                  ),
                ),
                child: Align(
                  alignment: AlignmentDirectional.topEnd,
                  child: Padding(
                    // `space-3` from the photo's own corner.
                    padding: const EdgeInsets.all(
                      AppSpacing.space3 -
                          EventCoverAmounts.pickedRing -
                          EventCoverAmounts.pickedTickEdge,
                    ),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: c.plum,
                        shape: CircleBorder(
                          side: BorderSide(
                            color: c.onPlum,
                            width: EventCoverAmounts.pickedTickEdge,
                          ),
                        ),
                      ),
                      child: SizedBox.fromSize(
                        size: const Size.square(
                          AppSizes.avatarXs +
                              2 * EventCoverAmounts.pickedTickEdge,
                        ),
                        child: Center(
                          child: AppIcon(
                            AppIcons.check,
                            size: EventCoverAmounts.pickedTick,
                            color: c.onPlum,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
