import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/groups/group_summary.dart';

/// A row of `my_groups()` for [groupId], named after it unless [name] is
/// given, for tests that need a groups list without a crew.
GroupSummary groupRow(
  String groupId, {
  String? name,
  CrewRole role = CrewRole.member,
  bool muted = false,
  int memberCount = 2,
  int waitingCount = 0,
}) => GroupSummary(
  groupId: groupId,
  name: name ?? 'Group $groupId',
  role: role,
  muted: muted,
  joinedAt: DateTime.utc(2026, 11, 1, 18),
  memberCount: memberCount,
  ownerName: 'Sam',
  waitingCount: waitingCount,
);
