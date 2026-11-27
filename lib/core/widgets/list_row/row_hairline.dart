import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import 'list_group_position.dart';

/// The 1px `border` hairline above a row in a list group (ListRow README):
/// it starts where the row's text starts and runs to the right edge. The
/// first row in a group has none, and nor does the last one below it.
class RowHairline extends StatelessWidget {
  const RowHairline({super.key, required this.hasLeading, required this.child});

  /// True when the row starts with an `avatar-sm` avatar or icon tile, so
  /// the line starts after it.
  final bool hasLeading;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (ListGroupPosition.isFirstOf(context)) return child;
    return Stack(
      children: [
        child,
        PositionedDirectional(
          top: 0,
          start: hasLeading
              ? AppSpacing.space4 + AppSizes.avatarSm + AppSpacing.space3
              : AppSpacing.space4,
          end: 0,
          child: Divider(height: 0, color: context.colors.border),
        ),
      ],
    );
  }
}
