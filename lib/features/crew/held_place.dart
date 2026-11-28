import 'package:material_ui/material_ui.dart';

/// Holds the place of something on its way (Loading README, Skeleton:
/// "Match the real layout's row height so nothing jumps when content
/// lands"): [child] is laid out at its real size but not shown, read or
/// tapped, and [over], if given, is drawn in its place, such as a skeleton
/// block.
///
/// So a crew skeleton takes the size of what replaces it, wraps where it
/// wraps at large text sizes, and nothing moves when it lands.
class HeldPlace extends StatelessWidget {
  const HeldPlace({super.key, required this.child, this.over});

  final Widget child;
  final Widget? over;

  @override
  Widget build(BuildContext context) {
    final drawn = over;
    final held = Visibility(
      visible: false,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: child,
    );
    if (drawn == null) return held;
    return Stack(
      children: [
        held,
        Positioned.fill(child: drawn),
      ],
    );
  }
}
