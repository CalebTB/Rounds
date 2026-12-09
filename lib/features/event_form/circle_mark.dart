import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// A circle's mark in Who's it for (V2CircleWho, V2CircleCreate): round
/// where a group's is square, `avatar-sm` across, the circle's first
/// letter in `label`. Circles take the tints in turn by their [place]
/// among the person's circles in the group, from `mint`, as the board
/// draws Climbers in `mint-tint` and Book club after it in `sunny-tint`.
/// Decoration: the row says the name. At very large text sizes the letter
/// shrinks to fit rather than spill.
class CircleMark extends StatelessWidget {
  const CircleMark({super.key, required this.name, required this.place});

  final String name;
  final int place;

  static const _tints = [
    GroupTileTint.mint,
    GroupTileTint.sunny,
    GroupTileTint.coral,
    GroupTileTint.lavender,
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (ground, ink) = switch (_tints[place % _tints.length]) {
      GroupTileTint.lavender => (c.lavender, c.text),
      GroupTileTint.sunny => (c.sunnyTint, c.sunnyInk),
      GroupTileTint.mint => (c.mintTint, c.mintInk),
      GroupTileTint.coral => (c.coralTint, c.coralInk),
    };
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: const Size.square(AppSizes.avatarSm),
        child: DecoratedBox(
          decoration: BoxDecoration(color: ground, shape: BoxShape.circle),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                AppAvatar.initialOf(name),
                style: AppTextStyles.label.copyWith(color: ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
