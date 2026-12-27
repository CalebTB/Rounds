import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// The mark at the end of a row in the theme picker, in an `icon-md` box
/// (V2ThemePick): a check on a `plum` circle for the theme on now, and a
/// `text-subtle` ring for the others.
///
/// [on] runs from the ring, at 0, to the check, at 1 (Motion 72): the check
/// pops in from `GroupThemeAmounts.popFrom` on `easePop` while it fades in,
/// and on the way out fades where it is. With Reduce Motion on it only
/// fades.
class GroupThemeMark extends StatelessWidget {
  const GroupThemeMark({super.key, required this.on});

  final Animation<double> on;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final still = ReduceMotion.isOn(context);
    final ring = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: c.textSubtle, width: Hairlines.ring),
      ),
    );
    final check = DecoratedBox(
      decoration: BoxDecoration(shape: BoxShape.circle, color: c.plum),
      child: Center(
        child: AppIcon(
          AppIcons.check,
          size: GroupThemeAmounts.checkIcon,
          color: c.onPlum,
          ground: c.plum,
        ),
      ),
    );
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.iconMd),
      child: AnimatedBuilder(
        animation: on,
        builder: (context, _) {
          final popping = !still && on.status == AnimationStatus.forward;
          final scale = popping
              ? GroupThemeAmounts.popFrom +
                    (1 - GroupThemeAmounts.popFrom) *
                        AppEasing.easePop.transform(on.value)
              : 1.0;
          return Stack(
            fit: StackFit.expand,
            children: [
              Opacity(opacity: 1 - on.value, child: ring),
              Opacity(
                opacity: on.value,
                child: Transform.scale(scale: scale, child: check),
              ),
            ],
          );
        },
      ),
    );
  }
}
