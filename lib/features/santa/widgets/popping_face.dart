import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/widgets.dart';

/// A person's face that can pop in and turn plum, for the two Secret Santa
/// motions: the faces on the ring while names are drawn (Motion 24) and
/// your match's face as it is revealed (Motion 8).
///
/// It is the avatar at [size], drawn in parts, so that only the circle
/// moves: the circle grows to [scale], while the initial stays at its own
/// size and fades in with [shown], since text never changes size in a
/// motion. [plum], from 0 to 1, lays `plum` over the circle and fades the
/// initial out, so no colour or letter says who it is.
///
/// [ring], when given, edges the circle with a 2px ring in that colour,
/// outside it, growing with it: for a face whose own ground is the ground
/// behind it, as a `plum` face on the plum match card, which would
/// otherwise be a bare letter.
class PoppingFace extends StatelessWidget {
  const PoppingFace({
    super.key,
    required this.person,
    required this.size,
    this.scale = 1,
    this.shown = 1,
    this.plum = 0,
    this.ring,
  });

  final AvatarPerson person;
  final AvatarSize size;
  final double scale;
  final double shown;
  final double plum;
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final photo = person.photo;
    final edge = ring;
    final seen = shown.clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: SizedBox(
        width: size.box,
        height: size.box,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: seen,
              child: Transform.scale(
                scale: scale,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: photo == null ? person.color.ground(c) : null,
                    image: photo == null
                        ? null
                        : DecorationImage(image: photo, fit: BoxFit.cover),
                    border: edge == null
                        ? null
                        : Border.all(
                            color: edge,
                            width: Hairlines.ring,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.plum.withValues(alpha: plum.clamp(0.0, 1.0)),
                    ),
                  ),
                ),
              ),
            ),
            if (photo == null)
              Opacity(
                opacity: seen * (1 - plum.clamp(0.0, 1.0)),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      AppAvatar.initialOf(person.name),
                      style: size.initialStyle.copyWith(
                        color: person.color.ink(c),
                      ),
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
