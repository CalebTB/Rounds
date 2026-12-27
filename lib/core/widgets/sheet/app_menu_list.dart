import 'package:material_ui/material_ui.dart';

import '../../theme/theme.dart';
import '../list_row/list_group_position.dart';

/// The choices in a sheet or a menu, as rows in one bordered group (Sheet
/// README, Choices; V2LookMenu): the text field's edge, 2px `fill` and
/// `radius-md`, with no ground and no shadow. Its rows are `AppMenuRow`s,
/// each under a hairline but the first. Never separate filled boxes.
///
/// A group of one row has the edge and no line.
///
/// It tells each child whether it is the group's first, as an
/// `AppListGroup` does, so rows that come and go can be one
/// `UnfoldingList` child: a row taken off the list folds away and the
/// rows under it close up, the new first row losing its line.
class AppMenuList extends StatelessWidget {
  const AppMenuList({super.key, required this.children});

  /// `AppMenuRow`s, or what wraps one.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadii.radiusMd),
        border: Border.all(color: context.colors.fill, width: Hairlines.ring),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++)
            ListGroupPosition(isFirst: i == 0, child: children[i]),
        ],
      ),
    );
  }
}
