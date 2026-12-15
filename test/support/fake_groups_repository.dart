import 'dart:async';

import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/groups/group_summary.dart';
import 'package:rounds/features/groups/groups_repository.dart';

import 'fake_crew_repository.dart';

/// The caller's groups as `my_groups()` would list them, read from a
/// [FakeCrewRepository], so starting, joining, leaving and removals there
/// show here too. Oldest joined first.
///
/// The next event and the waiting count are none and 0 unless a test puts
/// them in [extras], by group id, as a change to the listed row.
class FakeGroupsRepository implements GroupsRepository {
  FakeGroupsRepository(this.crew, {required this.caller});

  final FakeCrewRepository crew;
  final String? Function() caller;

  /// Changes to a group's row, by group id: its next event, its waiting
  /// count.
  final extras = <String, GroupSummary Function(GroupSummary row)>{};

  /// The groups muted, by person, then group.
  final muted = <String, Set<String>>{};

  /// Each `setMuted`, in order.
  final mutes = <({String groupId, bool muted})>[];

  /// The groups with nudges turned down, by person, then group.
  final nudgesOff = <String, Set<String>>{};

  /// Each `setNudgesOff`, in order.
  final nudgesOffSent = <({String groupId, bool off})>[];

  Object? failure;
  Object? muteFailure;
  Object? nudgesOffFailure;
  Completer<void>? hold;
  int reads = 0;

  @override
  Future<List<GroupSummary>> myGroups() async {
    reads++;
    await hold?.future;
    final refused = failure;
    if (refused != null) throw refused;
    final me = caller();
    if (me == null) return const [];
    return [for (final id in crew.groupsOf(me)) _row(me, id)];
  }

  @override
  Future<void> setMuted(String groupId, bool muted) async {
    mutes.add((groupId: groupId, muted: muted));
    await hold?.future;
    final refused = muteFailure;
    if (refused != null) throw refused;
    final me = caller()!;
    final mine = this.muted[me] ??= {};
    muted ? mine.add(groupId) : mine.remove(groupId);
  }

  @override
  Future<void> setNudgesOff(String groupId, bool off) async {
    nudgesOffSent.add((groupId: groupId, off: off));
    await hold?.future;
    final refused = nudgesOffFailure;
    if (refused != null) throw refused;
    final me = caller()!;
    final mine = nudgesOff[me] ??= {};
    off ? mine.add(groupId) : mine.remove(groupId);
  }

  GroupSummary _row(String me, String groupId) {
    final owner = crew.ownerOf(groupId);
    final row = GroupSummary(
      groupId: groupId,
      name: crew.nameOf(groupId),
      photoPath: crew.photoOf(groupId),
      role: owner == me ? CrewRole.owner : CrewRole.member,
      muted: muted[me]?.contains(groupId) ?? false,
      nudgesOff: nudgesOff[me]?.contains(groupId) ?? false,
      joinedAt: crew.joinedAtOf(groupId, me),
      memberCount: crew.membersOf(groupId).length,
      ownerName: crew.people[owner]?.firstName ?? '',
      waitingCount: 0,
    );
    return extras[groupId]?.call(row) ?? row;
  }
}
