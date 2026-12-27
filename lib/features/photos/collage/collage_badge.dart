import 'package:material_ui/material_ui.dart';

import '../../../core/theme/collage_amounts.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The ring in the corner of a photo that can be picked, and the number on
/// one that is (V2CollagePick): white round a see-through middle, then
/// `plum` with the number.
///
/// Motion 58: the number pops on, on Pop in `durationFast`, and the plum
/// goes the same way when the photo is taken out. A number that closes up
/// after another only changes its figure. With Reduce Motion on it fades.
///
/// A screen reader hears the number from the photo it is on.
class CollageBadge extends StatelessWidget {
  const CollageBadge({super.key, required this.number});

  /// From 1, or null while the photo isn't picked.
  final int? number;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final plan = ReduceMotion.plan(
      context,
      duration: AppDurations.durationFast,
      curve: AppEasing.easePop,
    );
    final number = this.number;
    return ExcludeSemantics(
      child: Align(
        alignment: AlignmentDirectional.topEnd,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space2),
          child: SizedBox.fromSize(
            size: const Size.square(AppSizes.avatarXs),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _disc(c, c.scrim),
                KeptSwitcher(
                  duration: plan.duration,
                  switchInCurve: plan.curve,
                  switchOutCurve: AppEasing.easeSettle,
                  transitionBuilder: (child, run) => AnimatedBuilder(
                    animation: run,
                    child: child,
                    builder: (context, child) => Opacity(
                      opacity: run.value.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: plan.moves
                            ? CollageAmounts.popFrom +
                                  (1 - CollageAmounts.popFrom) * run.value
                            : 1,
                        child: child,
                      ),
                    ),
                  ),
                  layoutBuilder: (current, going) => Stack(
                    fit: StackFit.expand,
                    children: [...going, ?current],
                  ),
                  child: number == null
                      ? null
                      : _disc(
                          c,
                          c.plum,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              '$number',
                              style: AppTextStyles.label.copyWith(
                                color: c.onPlum,
                              ),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _disc(AppColors c, Color ground, {Widget? child}) => DecoratedBox(
    decoration: BoxDecoration(
      color: ground,
      shape: BoxShape.circle,
      border: Border.all(
        color: c.onPlum,
        width: Hairlines.ring,
        strokeAlign: BorderSide.strokeAlignOutside,
      ),
    ),
    child: child == null ? null : Center(child: child),
  );
}

/// What lies over a photo in the pick grid: its [CollageBadge], or, once
/// six are picked, the ground over one that has to wait
/// (V2CollagePickFull).
class CollageTileCover extends StatelessWidget {
  const CollageTileCover({
    super.key,
    required this.number,
    required this.waits,
  });

  final int? number;

  /// Whether it can't be picked until another is taken out.
  final bool waits;

  @override
  Widget build(BuildContext context) {
    const fade = AppDurations.durationFast;
    return Stack(
      fit: StackFit.expand,
      children: [
        KeptOpacity(
          opacity: waits ? CollageAmounts.waitingVeil : 0,
          duration: fade,
          curve: AppEasing.easeSettle,
          child: ColoredBox(color: context.colors.bg),
        ),
        KeptOpacity(
          opacity: waits ? 0 : 1,
          duration: fade,
          curve: AppEasing.easeSettle,
          child: CollageBadge(number: number),
        ),
      ],
    );
  }
}
