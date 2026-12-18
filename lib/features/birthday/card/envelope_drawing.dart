import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'card_confetti.dart';

/// The envelope's picture in its window (V2BdayEnvelope, Motion 49): a 4:3
/// panel of `bg`, `radius-lg`, with the 1px `outline` edge and six pieces
/// of confetti, round a plum envelope 72% as wide: its lavender flap, the
/// seal with [groupName]'s letter in coral, ringed in plum, and
/// [personName] along its foot in `headline`, `on-plum`.
///
/// Motion 49 moves it through the step values, each 0 to 1: [wobble]
/// turns it once a `tilt-lg` each way; after the tap [sealGone] fades the
/// seal, [flap] turns the flap down flat, [backFlap] turns it up behind,
/// and [peek] lifts the letter out of it.
///
/// A drawing: its words keep their drawn size at every text size, and a
/// screen reader hears it as one image, [label].
class EnvelopeDrawing extends StatelessWidget {
  const EnvelopeDrawing({
    super.key,
    required this.groupName,
    required this.personName,
    required this.label,
    this.wobble = 0,
    this.sealGone = 0,
    this.flap = 0,
    this.backFlap = 0,
    this.peek = 0,
  });

  final String groupName;
  final String? personName;
  final String label;
  final double wobble;
  final double sealGone;
  final double flap;
  final double backFlap;
  final double peek;

  static const _corners = BorderRadius.all(Radius.circular(AppRadii.radiusLg));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      image: true,
      label: label,
      child: ExcludeSemantics(
        child: MediaQuery.withNoTextScaling(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: BirthdayAmounts.envelopeMinHeight,
            ),
            child: AspectRatio(
              aspectRatio: BirthdayAmounts.envelopePictureAspect,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.bg,
                  borderRadius: _corners,
                  border: Border.all(color: c.outline),
                ),
                child: ClipRRect(
                  borderRadius: _corners,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      const CardConfetti(
                        pieces: BirthdayAmounts.envelopeConfetti,
                      ),
                      Center(
                        child: FractionallySizedBox(
                          widthFactor: BirthdayAmounts.envelopeWidthShare,
                          child: AspectRatio(
                            aspectRatio: BirthdayAmounts.envelopeAspect,
                            child: Transform.rotate(
                              angle: wobble * AppAngles.tiltLg,
                              child: LayoutBuilder(
                                builder: (context, room) => _Envelope(
                                  size: room.biggest,
                                  drawing: this,
                                ),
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
          ),
        ),
      ),
    );
  }
}

/// The envelope itself, [size] big: the back flap, the plum body, the
/// letter, and the front with its flap, fold, seal and name.
class _Envelope extends StatelessWidget {
  const _Envelope({required this.size, required this.drawing});

  final Size size;
  final EnvelopeDrawing drawing;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final w = size.width;
    final h = size.height;
    final flapTall = h * BirthdayAmounts.flapShare;
    final inset = BirthdayAmounts.letterInsetShare;
    final letterTall = h * (1 - inset * 2);
    final front = BorderRadius.circular(AppRadii.radiusMd);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (drawing.backFlap > 0)
          Positioned(
            left: 0,
            right: 0,
            top: -flapTall,
            height: flapTall,
            child: _Turned(
              turn: 1 - drawing.backFlap,
              alignment: Alignment.bottomCenter,
              child: _Shape(
                color: c.lavender,
                points: const [Offset(0, 1), Offset(1, 1), Offset(0.5, 0)],
              ),
            ),
          ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: c.plum,
              borderRadius: front,
              boxShadow: context.shadows.shadowFloat,
            ),
          ),
        ),
        Positioned(
          left: w * inset,
          right: w * inset,
          top: h * inset,
          bottom: h * inset,
          child: Transform.translate(
            offset: Offset(
              0,
              -drawing.peek * BirthdayAmounts.letterPeekShare * letterTall,
            ),
            child: const _Letter(),
          ),
        ),
        Positioned.fill(
          child: ClipRRect(
            borderRadius: front,
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  height: flapTall,
                  child: _Turned(
                    turn: drawing.flap,
                    alignment: Alignment.topCenter,
                    child: _Shape(
                      color: c.lavender,
                      points: const [
                        Offset(0, 0),
                        Offset(1, 0),
                        Offset(0.5, 1),
                      ],
                    ),
                  ),
                ),
                Positioned.fill(
                  child: _Shape(
                    color: c.plum,
                    points: const [
                      Offset(0, 0),
                      Offset(0.5, BirthdayAmounts.pocketPointShare),
                      Offset(1, 0),
                      Offset(1, 1),
                      Offset(0, 1),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: h * BirthdayAmounts.foldShare,
                  child: Opacity(
                    opacity: BirthdayAmounts.foldOpacity,
                    child: _Shape(
                      color: c.plum,
                      points: const [
                        Offset(0, 1),
                        Offset(0.5, BirthdayAmounts.foldPointShare),
                        Offset(1, 1),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: w / 2 - AppSizes.avatarMd / 2,
                  top: flapTall - AppSizes.avatarMd / 2,
                  child: Opacity(
                    opacity: 1 - drawing.sealGone,
                    child: _Seal(groupName: drawing.groupName),
                  ),
                ),
                if (drawing.personName case final name?)
                  Positioned(
                    left: AppSpacing.space2,
                    right: AppSpacing.space2,
                    bottom: AppSpacing.space3,
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.headline.copyWith(color: c.onPlum),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// [child] turned [turn] of a quarter about its [alignment] edge, seen in
/// perspective, as a flap folds (Motion 49, `eFlapA`, `eFlapB`).
class _Turned extends StatelessWidget {
  const _Turned({
    required this.turn,
    required this.alignment,
    required this.child,
  });

  final double turn;
  final Alignment alignment;
  final Widget child;

  @override
  Widget build(BuildContext context) => Transform(
    alignment: alignment,
    transform: Matrix4.identity()
      ..setEntry(3, 2, 1 / BirthdayAmounts.flapPerspective)
      ..rotateX(turn * math.pi / 2),
    child: child,
  );
}

/// [color] filling the shape through [points], each a share of the room's
/// width and height.
class _Shape extends StatelessWidget {
  const _Shape({required this.color, required this.points});

  final Color color;
  final List<Offset> points;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _SharesClipper(points),
    child: ColoredBox(color: color),
  );
}

class _SharesClipper extends CustomClipper<Path> {
  const _SharesClipper(this.points);

  final List<Offset> points;

  @override
  Path getClip(Size size) => Path()
    ..addPolygon([
      for (final point in points)
        Offset(point.dx * size.width, point.dy * size.height),
    ], true);

  @override
  bool shouldReclip(_SharesClipper oldClipper) => oldClipper.points != points;
}

/// The seal: an `avatar-md` coral circle with the group's letter in
/// `label`, `on-coral`, ringed in plum.
class _Seal extends StatelessWidget {
  const _Seal({required this.groupName});

  final String groupName;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return SizedBox(
      width: AppSizes.avatarMd,
      height: AppSizes.avatarMd,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.coral,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(color: c.plum, spreadRadius: BirthdayAmounts.sealRing),
          ],
        ),
        child: Center(
          child: Text(
            groupInitial(groupName),
            style: AppTextStyles.label.copyWith(color: c.onCoral),
          ),
        ),
      ),
    );
  }
}

/// The letter inside: a `surface` card, `radius-sm` with
/// `shadow-control`, padded `space-3`, with three tinted lines `space-2`
/// tall and `space-2` apart.
class _Letter extends StatelessWidget {
  const _Letter();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tints = [c.coralTint, c.mintTint, c.sunnyTint];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusSm),
        boxShadow: context.shadows.shadowControl,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.space2,
          children: [
            for (var i = 0; i < tints.length; i++)
              FractionallySizedBox(
                widthFactor: BirthdayAmounts.letterLineShares[i],
                child: SizedBox(
                  height: AppSpacing.space2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tints[i],
                      borderRadius: BorderRadius.circular(AppRadii.radiusPill),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
