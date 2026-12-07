import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme.dart';
import '../../../core/widgets/card/group_initial.dart';

/// A group's letter in the group selector: the pill's `chip-md` circle in
/// `caption-strong` ([GroupSelectorTile.pill]) or a menu row's `avatar-sm`
/// square in `radius-xs` and `label` ([GroupSelectorTile.row]), the name's
/// first letter skipping a leading "The" (`groupInitial`).
///
/// Each group keeps its colour by its [place] in the person's groups,
/// oldest joined first: `lavender`, then `sunny-tint`, `mint-tint` and
/// `coral-tint` with their inks, round again (V2SelectorOpen, Motion 18).
/// Decoration: the row or pill says the name.
class GroupSelectorTile extends StatelessWidget {
  const GroupSelectorTile.pill({
    super.key,
    required this.name,
    required this.place,
  }) : _box = AppSizes.chipMd,
       _radius = AppRadii.radiusPill,
       _style = AppTextStyles.captionStrong;

  const GroupSelectorTile.row({
    super.key,
    required this.name,
    required this.place,
  }) : _box = AppSizes.avatarSm,
       _radius = AppRadii.radiusXs,
       _style = AppTextStyles.label;

  final String name;

  /// Where the group is among the person's groups, from 0.
  final int place;

  final double _box;
  final double _radius;
  final TextStyle _style;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (ground, ink) = switch (place % 4) {
      0 => (c.lavender, c.text),
      1 => (c.sunnyTint, c.sunnyInk),
      2 => (c.mintTint, c.mintInk),
      _ => (c.coralTint, c.coralInk),
    };
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: Size.square(_box),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ground,
            borderRadius: BorderRadius.circular(_radius),
          ),
          child: Center(
            // At very large text the letter shrinks to fit the tile.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                groupInitial(name),
                style: _style.copyWith(color: ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
