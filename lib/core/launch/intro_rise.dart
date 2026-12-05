import 'package:material_ui/material_ui.dart';

import '../theme/launch_amounts.dart';

/// Something rising into its place as Welcome builds in under the logo
/// (Motion 1 `lRise`): from a little below and clear, to its place. It
/// moves and fades, never changes size, and takes no taps until it has
/// started to show.
class IntroRise extends StatelessWidget {
  const IntroRise({super.key, required this.rise, required this.child});

  /// 0 to 1, on its curve.
  final Animation<double> rise;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: rise,
      builder: (context, child) {
        final t = rise.value;
        return IgnorePointer(
          ignoring: t <= 0,
          child: Opacity(
            opacity: t.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, LaunchAmounts.riseDrop * (1 - t)),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}
