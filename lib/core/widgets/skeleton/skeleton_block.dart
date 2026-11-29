import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'skeleton_pulse.dart';

/// A `fill` block standing in for something that is on its way (Loading
/// README, Skeleton): `radius-xs` where text or a tile will be, a circle
/// where an avatar will be.
///
/// Give it the size of the real thing from its size token, so nothing
/// jumps when the content lands. For a line of text, use `SkeletonText`,
/// which follows the text size. It pulses, in step with every other block
/// (`SkeletonPulse`), and holds still with Reduce Motion on.
class SkeletonBlock extends StatelessWidget {
  /// A block [height] tall and [width] wide; without a [width] it fills the
  /// width it is given, which must be bounded.
  const SkeletonBlock({
    super.key,
    required this.height,
    this.width,
    this.radius = AppRadii.radiusXs,
  });

  /// A circle the size of an avatar, such as `AppSizes.avatarSm`.
  const SkeletonBlock.circle({super.key, required double size})
    : height = size,
      width = size,
      radius = AppRadii.radiusPill;

  final double height;
  final double? width;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: width ?? double.infinity,
        height: height,
        child: SkeletonPulse(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.colors.fill,
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
        ),
      ),
    );
  }
}
