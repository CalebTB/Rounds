import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';
import 'popping_face.dart';

/// How one face on the ring shows at a moment: its circle's scale, how far
/// it has faded in, and how far it has turned plum.
typedef RingFace = ({double scale, double shown, double plum});

/// The faces of everyone who is in, evenly round a ring
/// `MotionAmounts.drawRingRadius` from its middle (Motion 24 · Drawing
/// names). Each is an `avatar-md` face that stays upright as the ring
/// turns by [turn] radians; [open] from 1 to 0 draws them in to the
/// middle. [looks] says how each face of [people] shows, one for each.
///
/// The ring is a drawing sized by its tokens; on a phone too narrow for it
/// it shrinks to fit, whole.
class DrawingRing extends StatelessWidget {
  const DrawingRing({
    super.key,
    required this.people,
    required this.looks,
    required this.turn,
    required this.open,
  });

  final List<AvatarPerson> people;
  final List<RingFace> looks;
  final double turn;
  final double open;

  @override
  Widget build(BuildContext context) {
    const radius = MotionAmounts.drawRingRadius;
    const side = radius * 2 + AppSizes.avatarMd;
    final count = people.length;
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: side,
        height: side,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            for (var i = 0; i < count; i++)
              Transform.translate(
                offset: _placeOf(i, count, radius * open),
                child: PoppingFace(
                  person: people[i],
                  size: AvatarSize.md,
                  scale: looks[i].scale,
                  shown: looks[i].shown,
                  plum: looks[i].plum,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Where face [i] of [count] sits, from the ring's middle, the first at
  /// the top and the rest round clockwise, all turned by [turn].
  Offset _placeOf(int i, int count, double radius) {
    final angle = 2 * math.pi * i / count + turn;
    return Offset(radius * math.sin(angle), -radius * math.cos(angle));
  }
}
