import 'package:flutter/foundation.dart';

import '../circles/circle.dart';

/// What New event's Who's it for can pick (V2CircleWho, Sprint 16.5): the
/// group, named [groupName], or one of the caller's [circles] in it, oldest
/// first. [groupPlace] is the group's place among the person's groups,
/// from 0, which its square mark is tinted by, as in the group selector.
@immutable
class WhosItFor {
  const WhosItFor({
    required this.groupName,
    required this.groupPlace,
    required this.circles,
  });

  final String groupName;
  final int groupPlace;
  final List<Circle> circles;

  /// Whether there is anything to choose: with no circles in the group,
  /// an event is always for the group, and the row doesn't show.
  bool get offersChoice => circles.isNotEmpty;

  /// The circle with [id] among [circles], or null.
  Circle? circle(String? id) {
    if (id == null) return null;
    for (final circle in circles) {
      if (circle.id == id) return circle;
    }
    return null;
  }

  /// The place of the circle with [id] among [circles], from 0, which its
  /// round mark is tinted by, or 0 when it isn't there.
  int placeOf(String id) {
    final index = circles.indexWhere((circle) => circle.id == id);
    return index < 0 ? 0 : index;
  }

  @override
  bool operator ==(Object other) =>
      other is WhosItFor &&
      other.groupName == groupName &&
      other.groupPlace == groupPlace &&
      listEquals(other.circles, circles);

  @override
  int get hashCode =>
      Object.hash(groupName, groupPlace, Object.hashAll(circles));
}

/// What the Who's it for sheet closed with: the circle tapped, or the
/// group when [circleId] is null.
@immutable
class WhoPicked {
  const WhoPicked(this.circleId);

  final String? circleId;
}
