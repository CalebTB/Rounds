import '../crew/crew_group.dart';
import '../crew/crew_roster.dart';
import 'circle.dart';

/// The people in [circle] who are still in [group], in the order a circle
/// shows them: you first, then everyone else as the Crew tab sorts them
/// (`crewRoster`). Anyone who has left the group isn't shown.
List<CrewMember> circlePeople(
  Circle circle,
  CrewGroup group,
  String? personId,
) {
  final inIt = circle.memberIds.toSet();
  return [
    for (final member in crewRoster(group, personId))
      if (inIt.contains(member.id)) member,
  ];
}
