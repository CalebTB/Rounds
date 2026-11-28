import 'crew_group.dart';
import 'name_sort_key.dart';

/// The Crew tab's member list, in the order it shows them (set 6 build
/// notes): you first, then everyone else by first name, accents and case
/// aside ("Élodie" with the E's). Two people with the same first name keep
/// the order they joined in.
List<CrewMember> crewRoster(CrewGroup group, String? personId) {
  final me = personId == null ? null : group.member(personId);
  final others = personId == null ? [...group.members] : group.others(personId);
  final keys = {
    for (final member in others) member.id: nameSortKey(member.firstName),
  };
  others.sort((a, b) {
    final byName = keys[a.id]!.compareTo(keys[b.id]!);
    return byName != 0 ? byName : a.joinOrder.compareTo(b.joinOrder);
  });
  return [?me, ...others];
}
