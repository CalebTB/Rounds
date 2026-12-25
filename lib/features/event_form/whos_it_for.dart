import 'package:flutter/foundation.dart';

import '../circles/circle.dart';

/// What New event's Who's it for can pick (V2CircleWho, Sprint 16.5;
/// V2CreateWhoSheet, Sprint 17): the group, named [groupName], the group
/// plus guests, one of the caller's [circles] in it, oldest first, or just
/// a guest list. [groupPlace] is the group's place among the person's groups,
/// from 0, which its square mark is tinted by, as in the group selector.
@immutable
class WhosItFor {
  const WhosItFor({
    required this.groupName,
    required this.groupPlace,
    required this.circles,
    this.offersGuestList = true,
  });

  final String groupName;
  final int groupPlace;
  final List<Circle> circles;

  /// Whether just a guest list is offered: not for an event made from a
  /// headcount, which is always its group's (Chat piece 2).
  final bool offersGuestList;

  /// Whether there is anything to choose: always, since Sprint 17 offers
  /// the group plus guests and a guest list beside the group.
  bool get offersChoice => true;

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
      other.offersGuestList == offersGuestList &&
      listEquals(other.circles, circles);

  @override
  int get hashCode => Object.hash(
    groupName,
    groupPlace,
    offersGuestList,
    Object.hashAll(circles),
  );
}

/// Who an event outside a circle is for (Sprint 17): the group, the group
/// plus anyone with its link, or just a guest list, a one-off with no
/// group.
enum WhoFor { group, groupAndGuests, guestList }

/// What the Who's it for sheet closed with: the circle tapped, or, when
/// [circleId] is null, [whoFor].
@immutable
class WhoPicked {
  const WhoPicked(this.circleId, [this.whoFor = WhoFor.group]);

  /// Just a guest list, or the group plus guests.
  const WhoPicked.whoFor(WhoFor whoFor) : this(null, whoFor);

  final String? circleId;
  final WhoFor whoFor;
}
