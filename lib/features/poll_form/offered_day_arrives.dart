import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// One piece of Start a poll's strip as it arrives (Motion 75 · Up to 10
/// days): a day new to the strip ([fresh], read as the piece is first
/// built) pops into its place in `durationFast`, fading in on `easeSettle`
/// while it opens from its middle on `easePop`. It opens rather than
/// grows, so its day never changes size (build rule 6).
///
/// At the most days the Add tile goes as the new day takes its place:
/// [leaving] is the Add tile, given to the strip's last piece in the
/// build it goes in, and it fades out over that piece in the same
/// `durationFast`. It can't be tapped or heard on its way out.
///
/// With Reduce Motion on nothing opens: the day fades in and the Add tile
/// fades out, the fast crossfade.
class OfferedDayArrives extends StatefulWidget {
  const OfferedDayArrives({
    super.key,
    required this.fresh,
    required this.child,
    this.leaving,
  });

  final bool fresh;
  final Widget child;
  final Widget? leaving;

  @override
  State<OfferedDayArrives> createState() => _OfferedDayArrivesState();
}

class _OfferedDayArrivesState extends State<OfferedDayArrives>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run = AnimationController(
    vsync: this,
    animationBehavior: ReduceMotion.behavior,
    duration: AppDurations.durationFast,
    value: 1,
  )..addStatusListener(_ended);

  /// Whether this run pops the piece in, and the Add tile it fades out.
  late bool _pops = widget.fresh;
  late Widget? _leaving = widget.leaving;

  @override
  void initState() {
    super.initState();
    if (_pops || _leaving != null) _run.forward(from: 0);
  }

  @override
  void didUpdateWidget(OfferedDayArrives oldWidget) {
    super.didUpdateWidget(oldWidget);
    final leaving = widget.leaving;
    if (leaving == null || _leaving != null) return;
    _leaving = leaving;
    // A piece already on its way in carries on; one at rest only loses
    // the Add tile over it.
    if (!_run.isAnimating) _run.forward(from: 0);
  }

  void _ended(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() {
      _pops = false;
      _leaving = null;
    });
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = ReduceMotion.isOn(context);
    return AnimatedBuilder(
      animation: _run,
      child: widget.child,
      builder: (context, piece) {
        final shown = AppEasing.easeSettle.transform(_run.value);
        final opens = _pops && !still && _run.value < 1;
        return Stack(
          children: [
            Opacity(
              opacity: _pops ? shown : 1,
              child: ClipRect(
                clipBehavior: opens ? Clip.hardEdge : Clip.none,
                clipper: opens
                    ? _OpensFromMiddle(AppEasing.easePop.transform(_run.value))
                    : null,
                child: piece,
              ),
            ),
            if (_leaving case final leaving?)
              PositionedDirectional(
                top: 0,
                start: 0,
                child: IgnorePointer(
                  child: ExcludeSemantics(
                    child: Opacity(opacity: 1 - shown, child: leaving),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The piece's own box about its middle, [open] of the way to all of it:
/// past 1 on `easePop`'s overshoot, still all of the piece.
class _OpensFromMiddle extends CustomClipper<Rect> {
  const _OpensFromMiddle(this.open);

  final double open;

  @override
  Rect getClip(Size size) {
    final share = open.clamp(0.0, double.infinity);
    return Rect.fromCenter(
      center: size.center(Offset.zero),
      width: size.width * share,
      height: size.height * share,
    );
  }

  @override
  bool shouldReclip(_OpensFromMiddle oldClipper) => oldClipper.open != open;
}
