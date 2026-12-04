import 'package:material_ui/material_ui.dart';

/// The logo through Motion 1: it gathers in the middle of the screen, then
/// lifts out of the way to its place on Welcome ("Logo lifts").
///
/// Its place is Welcome's own layout, so the lift starts from however far
/// that place is from the middle of this phone's screen, measured once
/// after the first frame. Nothing of the logo shows on that frame yet.
class IntroLift extends StatefulWidget {
  const IntroLift({super.key, required this.lift, required this.child});

  /// 0 in the middle of the screen, 1 in its place, on its curve.
  final Animation<double> lift;
  final Widget child;

  @override
  State<IntroLift> createState() => _IntroLiftState();
}

class _IntroLiftState extends State<IntroLift> {
  final _place = GlobalKey();

  /// How far below its place the middle of the screen is.
  double _drop = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  void _measure() {
    if (!mounted) return;
    final box = _place.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final middle = box.localToGlobal(box.size.center(Offset.zero)).dy;
    final screenMiddle = MediaQuery.sizeOf(context).height / 2;
    setState(() => _drop = screenMiddle - middle);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.lift,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, _drop * (1 - widget.lift.value)),
        child: child,
      ),
      child: KeyedSubtree(key: _place, child: widget.child),
    );
  }
}
