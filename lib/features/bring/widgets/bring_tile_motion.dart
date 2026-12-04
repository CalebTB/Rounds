import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// The parts of Motion 20 · Claim an item a bring list tile is made of.
/// Every change of a tile's look is a fade over `durationFast`: its ground
/// and outline, and its bottom line, each crossfade from the old to the
/// new. On a claim your face also pops in beside "You" ([BringFacePop]).
/// Nothing moves or scales but the face's circle opening, so with Reduce Motion on the
/// tile asks for no pop and what is left is the fast crossfade.

/// [child], the tile's ground and outline for its look, crossfading from
/// the one before whenever its [key] changes: "the tile fills mint, its
/// outline fades". It fills the tile behind its words.
class BringGroundFade extends StatelessWidget {
  const BringGroundFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => KeptSwitcher(
    duration: AppDurations.durationFast,
    switchInCurve: AppEasing.easeSettle,
    switchOutCurve: AppEasing.easeSettle,
    layoutBuilder: (current, previous) =>
        Stack(fit: StackFit.expand, children: [...previous, ?current]),
    child: child,
  );
}

/// [child], the tile's bottom line, fading in where the one before fades
/// out whenever its [key] changes: Undo where Claim was, or "Still open"
/// where Claim was. The lines share the tile's width and sit at its
/// bottom, so the tile keeps its size and place while they swap.
class BringLineFade extends StatelessWidget {
  const BringLineFade({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => KeptSwitcher(
    duration: AppDurations.durationFast,
    switchInCurve: AppEasing.easeSettle,
    switchOutCurve: AppEasing.easeSettle,
    layoutBuilder: (current, previous) => Stack(
      // Each line takes the tile's width, so Undo can sit at its end.
      fit: StackFit.passthrough,
      alignment: AlignmentDirectional.bottomStart,
      children: [...previous, ?current],
    ),
    child: child,
  );
}

/// Your face, popping in from nothing on `easePop` in `durationFast` when
/// [pop] ("Your photo pops in beside “You”"); otherwise simply there.
///
/// The circle opens from its centre around the face rather than the face
/// growing, so an initial never changes size (build rule 6).
class BringFacePop extends StatelessWidget {
  const BringFacePop({super.key, required this.pop, required this.child});

  final bool pop;
  final Widget child;

  @override
  Widget build(BuildContext context) => KeptTween<double>(
    tween: Tween(begin: pop ? 0 : 1, end: 1),
    duration: AppDurations.durationFast,
    curve: AppEasing.easePop,
    child: child,
    builder: (context, grown, face) => Opacity(
      opacity: grown.clamp(0, 1),
      child: ClipPath(clipper: _OpeningCircle(grown), child: face),
    ),
  );
}

/// A circle at the middle of the face, [open] of the way to covering it:
/// past 1 on `easePop`'s overshoot, still all of the face.
class _OpeningCircle extends CustomClipper<Path> {
  const _OpeningCircle(this.open);

  final double open;

  @override
  Path getClip(Size size) => Path()
    ..addOval(
      Rect.fromCircle(
        center: size.center(Offset.zero),
        radius: size.longestSide / 2 * open.clamp(0, double.infinity),
      ),
    );

  @override
  bool shouldReclip(_OpeningCircle oldClipper) => oldClipper.open != open;
}
