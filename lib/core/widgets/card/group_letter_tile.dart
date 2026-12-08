import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'group_initial.dart';

/// How big a group's letter tile is: [lg] on a group's card (MvpCrew,
/// MvpHomeNew), [md] on a row of Your groups (V2YouGroups).
enum GroupTileSize { md, lg }

/// The ground a group's letter tile sits on, taken in turn by the group's
/// place among the person's groups (V2SelectorOpen, V2YouGroups), so
/// groups side by side tell apart and a group looks the same everywhere.
enum GroupTileTint {
  lavender,
  sunny,
  mint,
  coral;

  /// The tint for the group at [index] in a list, in turn.
  static GroupTileTint forIndex(int index) => values[index % values.length];
}

/// The group's letter tile, standing in for its photo until there is one:
/// a rounded square on [tint] with the name's first letter, skipping a
/// leading "The", "A" or "An" (`groupInitial`, decision 20). Decoration:
/// the card says the name.
///
/// At [GroupTileSize.lg] it is `avatar-lg` in `radius-lg` with the letter
/// in `title-1`; at [GroupTileSize.md] `avatar-md` in `radius-sm` with the
/// letter in `headline`. On `lavender` the letter is `text`; on a tint, its
/// ink. At very large text sizes the letter shrinks to fit rather than
/// spill.
class GroupLetterTile extends StatelessWidget {
  const GroupLetterTile({
    super.key,
    required this.name,
    this.size = GroupTileSize.lg,
    this.tint = GroupTileTint.lavender,
  });

  final String name;
  final GroupTileSize size;
  final GroupTileTint tint;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final initial = groupInitial(name);
    final (ground, ink) = switch (tint) {
      GroupTileTint.lavender => (c.lavender, c.text),
      GroupTileTint.sunny => (c.sunnyTint, c.sunnyInk),
      GroupTileTint.mint => (c.mintTint, c.mintInk),
      GroupTileTint.coral => (c.coralTint, c.coralInk),
    };
    final (side, radius, style) = switch (size) {
      GroupTileSize.lg => (
        AppSizes.avatarLg,
        AppRadii.radiusLg,
        AppTextStyles.title1,
      ),
      GroupTileSize.md => (
        AppSizes.avatarMd,
        AppRadii.radiusSm,
        AppTextStyles.headline,
      ),
    };
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: Size.square(side),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ground,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(initial, style: style.copyWith(color: ink)),
            ),
          ),
        ),
      ),
    );
  }
}
