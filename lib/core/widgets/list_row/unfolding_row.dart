import 'package:flutter/widgets.dart';

import '../../theme/theme.dart';
import '../motion/unfold.dart';
import 'list_group_position.dart';
import 'row_hairline.dart';

/// A row of a list group that comes and goes (`Unfold`), as Theme and
/// Album do in Group settings, with the hairline above it that every row
/// but the group's first has.
///
/// The line is drawn here and not by [row]: it lies on the row's top edge,
/// where `Unfold` would cut it.
class UnfoldingRow extends StatelessWidget {
  const UnfoldingRow({super.key, required this.open, required this.row});

  final bool open;

  /// The row, with its text starting `space-4` in.
  final Widget row;

  @override
  Widget build(BuildContext context) {
    final line = open ? RowHairline.lineFor(context) : null;
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Unfold(
          open: open,
          child: ListGroupPosition(isFirst: true, child: row),
        ),
        if (line != null)
          PositionedDirectional(
            top: 0,
            start: AppSpacing.space4,
            end: 0,
            child: line,
          ),
      ],
    );
  }
}
