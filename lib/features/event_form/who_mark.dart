import 'package:material_ui/material_ui.dart';

import '../circles/circle.dart';
import '../groups/selector/group_selector_tile.dart';
import 'circle_mark.dart';
import 'whos_it_for.dart';

/// The mark of who an event is for (V2CircleWho, V2CircleCreate): the
/// group's square letter tile, tinted as in the group selector, or, for
/// a [circle], its round mark.
class WhoMark extends StatelessWidget {
  const WhoMark({super.key, required this.choices, this.circle});

  final WhosItFor choices;

  /// The circle it is for, or null for the group.
  final Circle? circle;

  @override
  Widget build(BuildContext context) => switch (circle) {
    null => GroupSelectorTile.row(
      name: choices.groupName,
      place: choices.groupPlace,
    ),
    final circle => CircleMark(
      name: circle.name,
      place: choices.placeOf(circle.id),
    ),
  };
}
