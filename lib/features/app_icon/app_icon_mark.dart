import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// What ends a row of the app icon picker.
enum AppIconMarkKind {
  /// The icon on now: a check on a `plum` circle.
  on,

  /// One that can be picked: an empty ring.
  off,

  /// One that needs Rounds+: a padlock.
  locked,
}

/// The mark at the end of a picker row, in an `icon-md` box
/// (V2AppIconPick, V2AppIconLocked), and Motion 63's one move: the new
/// check pops in from `AppIconAmounts.popFrom` on `easePop` in
/// `durationFast` while it fades in, and the old one fades to its ring in
/// `durationFast`. Nothing else on the screen moves.
///
/// First built, it is in place. With Reduce Motion on the check only
/// fades.
class AppIconMark extends StatefulWidget {
  const AppIconMark(this.kind, {super.key});

  final AppIconMarkKind kind;

  @override
  State<AppIconMark> createState() => _AppIconMarkState();
}

class _AppIconMarkState extends State<AppIconMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _on = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: widget.kind == AppIconMarkKind.on ? 1 : 0,
  );

  @override
  void didUpdateWidget(AppIconMark oldWidget) {
    super.didUpdateWidget(oldWidget);
    final on = widget.kind == AppIconMarkKind.on;
    if (on == (oldWidget.kind == AppIconMarkKind.on)) return;
    if (on) {
      _on.forward();
    } else {
      _on.reverse();
    }
  }

  @override
  void dispose() {
    _on.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (widget.kind == AppIconMarkKind.locked) {
      return SizedBox.fromSize(
        size: const Size.square(AppSizes.iconMd),
        child: Center(
          child: AppIcon(
            AppIcons.lock,
            size: AppIconAmounts.lockIcon,
            color: c.textSubtle,
          ),
        ),
      );
    }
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
          size: AppIconAmounts.checkIcon,
          color: c.onPlum,
          ground: c.plum,
        ),
      ),
    );
    return SizedBox.fromSize(
      size: const Size.square(AppSizes.iconMd),
      child: AnimatedBuilder(
        animation: _on,
        builder: (context, _) {
          final shown = _on.value;
          // The pop only on the way in: on the way out it fades where it is.
          final popping = !still && _on.status == AnimationStatus.forward;
          final scale = popping
              ? AppIconAmounts.popFrom +
                    (1 - AppIconAmounts.popFrom) *
                        AppEasing.easePop.transform(shown)
              : 1.0;
          return Stack(
            fit: StackFit.expand,
            children: [
              Opacity(opacity: 1 - shown, child: ring),
              Opacity(
                opacity: shown,
                child: Transform.scale(scale: scale, child: check),
              ),
            ],
          );
        },
      ),
    );
  }
}
