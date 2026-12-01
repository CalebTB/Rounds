import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'list_group_position.dart';

/// The 1px `border` hairline above a row in a list group (ListRow README):
/// it starts where the row's text starts and runs to the right edge. The
/// first row in a group has none, and nor does the last one below it.
///
/// A row whose text can move, such as a step whose circle goes over its
/// words, lays out [lineFor] itself, from wherever its words start
/// (`TextAndEnd.edge`).
///
/// A group that pads its rows on both sides, as MvpNotify's does, gives
/// [endInset]: the line then stops that far short of the right edge.
class RowHairline extends StatelessWidget {
  const RowHairline({
    super.key,
    required this.hasLeading,
    required this.child,
    this.endInset = 0,
  });

  /// True when the row starts with an `avatar-sm` avatar or icon tile, so
  /// the line starts after it.
  final bool hasLeading;

  final Widget child;

  /// How far short of the row's end edge the line stops. Zero, the right
  /// edge, unless the board pads the group's rows on both sides.
  final double endInset;

  /// The line alone, or null for the first row in a group, which has none.
  static Widget? lineFor(BuildContext context) =>
      ListGroupPosition.isFirstOf(context)
      ? null
      : Divider(height: 0, color: context.colors.border);

  @override
  Widget build(BuildContext context) {
    final line = lineFor(context);
    if (line == null) return child;
    return Stack(
      children: [
        child,
        PositionedDirectional(
          top: 0,
          start: hasLeading
              ? AppSpacing.space4 + AppSizes.avatarSm + AppSpacing.space3
              : AppSpacing.space4,
          end: endInset,
          child: line,
        ),
      ],
    );
  }
}
