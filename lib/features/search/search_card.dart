import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';

/// The search page's card: rows on `surface` with the `outline` edge and
/// `radius-md` corners, a full-width `border` hairline between them
/// (V2SearchEmpty, V2SearchResults).
class SearchCard extends StatelessWidget {
  const SearchCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: c.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (index, child) in children.indexed) ...[
            if (index > 0) Divider(height: 0, color: c.border),
            child,
          ],
        ],
      ),
    );
  }
}

/// A round `avatar-md` tile with one of search's icons in it: the three
/// kinds before typing, a found place, and an event with no day yet.
class SearchKindTile extends StatelessWidget {
  const SearchKindTile({
    super.key,
    required this.icon,
    required this.ground,
    required this.ink,
  });

  final Widget icon;
  final Color ground;
  final Color ink;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(color: ground, shape: BoxShape.circle),
    child: Padding(
      padding: const EdgeInsets.all(
        (AppSizes.avatarMd - SearchAmounts.kindIcon) / 2,
      ),
      child: IconTheme.merge(
        data: IconThemeData(color: ink),
        child: icon,
      ),
    ),
  );
}
