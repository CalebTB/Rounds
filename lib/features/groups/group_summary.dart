import 'package:flutter/foundation.dart';

import '../../core/clock/calendar_day.dart';
import '../crew/crew_group.dart';

/// One of the signed-in person's groups, as the group selector lists it
/// (Sprint 16): a row of the server's `my_groups()`.
@immutable
class GroupSummary {
  const GroupSummary({
    required this.groupId,
    required this.name,
    required this.role,
    required this.muted,
    required this.joinedAt,
    required this.memberCount,
    required this.ownerName,
    required this.waitingCount,
    this.nudgesOff = false,
    this.photoPath,
    this.nextEventId,
    this.nextEventTitle,
    this.nextEventStartsAt,
    this.nextEventStartsOn,
  });

  final String groupId;
  final String name;

  /// The group photo's path in Storage, or null when it has none.
  final String? photoPath;

  /// The signed-in person's role in it.
  final CrewRole role;

  /// Whether they have muted its pushes. The bell still gets them.
  final bool muted;

  /// Whether they have turned nudges down for it: no asks to answer, pay
  /// or bring something from it (nudges-1). Event reminders still come.
  final bool nudgesOff;

  /// When they joined it. The list is oldest joined first.
  final DateTime joinedAt;

  final int memberCount;

  /// The owner's first name.
  final String ownerName;

  /// The group's next upcoming event, or null when it has none.
  final String? nextEventId;
  final String? nextEventTitle;

  /// The next event's start: a moment, or a day with no time. Both are
  /// null when there is no next event, or it has no day yet.
  final DateTime? nextEventStartsAt;
  final CalendarDay? nextEventStartsOn;

  /// Upcoming events with no answer from them, plus open date polls they
  /// haven't voted in.
  final int waitingCount;

  bool get isOwner => role == CrewRole.owner;

  GroupSummary withMuted(bool value) => _with(muted: value);

  GroupSummary withNudgesOff(bool value) => _with(nudgesOff: value);

  GroupSummary _with({bool? muted, bool? nudgesOff}) => GroupSummary(
    groupId: groupId,
    name: name,
    photoPath: photoPath,
    role: role,
    muted: muted ?? this.muted,
    nudgesOff: nudgesOff ?? this.nudgesOff,
    joinedAt: joinedAt,
    memberCount: memberCount,
    ownerName: ownerName,
    nextEventId: nextEventId,
    nextEventTitle: nextEventTitle,
    nextEventStartsAt: nextEventStartsAt,
    nextEventStartsOn: nextEventStartsOn,
    waitingCount: waitingCount,
  );

  @override
  bool operator ==(Object other) =>
      other is GroupSummary &&
      other.groupId == groupId &&
      other.name == name &&
      other.photoPath == photoPath &&
      other.role == role &&
      other.muted == muted &&
      other.nudgesOff == nudgesOff &&
      other.joinedAt == joinedAt &&
      other.memberCount == memberCount &&
      other.ownerName == ownerName &&
      other.nextEventId == nextEventId &&
      other.nextEventTitle == nextEventTitle &&
      other.nextEventStartsAt == nextEventStartsAt &&
      other.nextEventStartsOn == nextEventStartsOn &&
      other.waitingCount == waitingCount;

  @override
  int get hashCode => Object.hash(
    groupId,
    name,
    photoPath,
    role,
    muted,
    nudgesOff,
    joinedAt,
    memberCount,
    ownerName,
    nextEventId,
    nextEventTitle,
    nextEventStartsAt,
    nextEventStartsOn,
    waitingCount,
  );

  @override
  String toString() => 'GroupSummary($groupId, $name)';
}
