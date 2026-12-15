import '../../core/clock/calendar_day.dart';
import '../crew/crew_group.dart';
import 'group_summary.dart';

/// A [GroupSummary] as a `my_groups()` row: the server's columns, and the
/// same shape for the copy saved on the phone.
///
/// Reading throws a [FormatException] or a [TypeError] for anything else.
abstract final class GroupSummaryJson {
  static Map<String, Object?> toJson(GroupSummary group) => {
    'group_id': group.groupId,
    'name': group.name,
    'photo_path': group.photoPath,
    'role': group.role.name,
    'muted': group.muted,
    'nudges_off': group.nudgesOff,
    'joined_at': group.joinedAt.toIso8601String(),
    'member_count': group.memberCount,
    'owner_name': group.ownerName,
    'next_event_id': group.nextEventId,
    'next_event_title': group.nextEventTitle,
    'next_event_starts_at': group.nextEventStartsAt?.toIso8601String(),
    'next_event_starts_on': group.nextEventStartsOn?.isoDate,
    'waiting_count': group.waitingCount,
  };

  static GroupSummary fromJson(Map<String, dynamic> json) {
    final startsAt = json['next_event_starts_at'] as String?;
    final startsOn = json['next_event_starts_on'] as String?;
    return GroupSummary(
      groupId: json['group_id'] as String,
      name: json['name'] as String,
      photoPath: json['photo_path'] as String?,
      role: CrewRole.values.byName(json['role'] as String),
      muted: json['muted'] as bool,
      // A copy saved on the phone before nudges-1 has none: nudges on.
      nudgesOff: json['nudges_off'] as bool? ?? false,
      joinedAt: DateTime.parse(json['joined_at'] as String),
      memberCount: (json['member_count'] as num).toInt(),
      ownerName: json['owner_name'] as String? ?? '',
      nextEventId: json['next_event_id'] as String?,
      nextEventTitle: json['next_event_title'] as String?,
      nextEventStartsAt: startsAt == null ? null : DateTime.parse(startsAt),
      nextEventStartsOn: startsOn == null ? null : CalendarDay.parse(startsOn),
      waitingCount: (json['waiting_count'] as num).toInt(),
    );
  }
}
