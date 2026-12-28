import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';

/// The plum the top of the Buy screen and its thank-you sit on. [bare], it
/// draws nothing, so what is under shows through.
class BuyGround extends StatelessWidget {
  const BuyGround({super.key, required this.child, this.bare = false});

  final Widget child;
  final bool bare;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: bare ? Colors.transparent : context.colors.plum,
    child: child,
  );
}

/// The sheet under it, on `bg` with its top corners round over the plum
/// (`radius-xl`; V2PlusBuy), or square with larger text
/// (V2PlusBuyLarge). [bare] as [BuyGround]'s: the same widgets either way,
/// so what is on the sheet keeps its place in its motion.
class BuySheet extends StatelessWidget {
  const BuySheet({
    super.key,
    required this.child,
    this.bare = false,
    this.rounded = true,
  });

  final Widget child;
  final bool bare;
  final bool rounded;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ground = bare ? Colors.transparent : c.bg;
    final over = bare ? Colors.transparent : c.plum;
    return Stack(
      fit: StackFit.passthrough,
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          // Up over the plum by a line, so no seam shows between the two
          // while they move.
          top: rounded ? -Hairlines.ring : 0,
          height: PlusBuyAmounts.sheetCorner,
          child: ColoredBox(color: rounded ? over : ground),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: ground,
            borderRadius: rounded
                ? const BorderRadius.vertical(
                    top: Radius.circular(PlusBuyAmounts.sheetCorner),
                  )
                : null,
          ),
          child: child,
        ),
      ],
    );
  }
}
