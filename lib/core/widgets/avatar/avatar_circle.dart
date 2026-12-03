import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'avatar_color.dart';

/// The circle an avatar draws: the [initial] on its [color], or [photo]
/// centre-cropped into the same circle. While the photo loads, and if it
/// can't load, the initial on its colour shows in its place, so a face
/// never blinks empty and never changes size.
class AvatarCircle extends StatelessWidget {
  const AvatarCircle({
    super.key,
    required this.initial,
    required this.color,
    required this.box,
    required this.initialStyle,
    this.photo,
    this.ring,
  });

  final String initial;
  final AvatarColor color;
  final double box;
  final TextStyle initialStyle;
  final ImageProvider? photo;

  /// A 2px ring in the colour of the ground behind, for a stack.
  final Color? ring;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final image = photo;
    final edge = ring;
    final letter = Center(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(initial, style: initialStyle.copyWith(color: color.ink(c))),
      ),
    );
    return SizedBox.fromSize(
      size: Size.square(box),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          // Under the photo too, so the initial has its ground while the
          // photo loads; the loaded photo covers it.
          color: color.ground(c),
          border: edge == null
              ? null
              : Border.all(
                  color: edge,
                  width: Hairlines.ring,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
        ),
        child: image == null
            ? letter
            : ClipOval(
                child: Image(
                  image: image,
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  frameBuilder: (context, child, frame, synchronous) =>
                      frame == null && !synchronous ? letter : child,
                  errorBuilder: (context, error, stack) => letter,
                ),
              ),
      ),
    );
  }
}
