import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_roster.dart';

CrewMember person(String id, String name, int order) => CrewMember(
  id: id,
  firstName: name,
  birthMonth: 3,
  birthDay: 9,
  role: order == 0 ? CrewRole.owner : CrewRole.member,
  joinedAt: DateTime(2026, 11, 1).add(Duration(minutes: order)),
  joinOrder: order,
);

CrewGroup groupOf(List<CrewMember> members) => CrewGroup(
  id: 'g',
  name: 'The Usuals',
  ownerId: members.first.id,
  members: members,
);

List<String> idsOf(List<CrewMember> members) => [
  for (final member in members) member.id,
];

void main() {
  final group = groupOf([
    person('sam', 'Sam', 0),
    person('tess', 'tess', 1),
    person('alex', 'Alex', 2),
    person('me', 'Morgan', 3),
    person('dana', 'Dana', 4),
  ]);

  test('you first, then everyone by first name, in any case', () {
    expect(idsOf(crewRoster(group, 'me')), [
      'me',
      'alex',
      'dana',
      'sam',
      'tess',
    ]);
  });

  test('accents aside: Élodie sorts with the E\'s, Øyvind with the O\'s', () {
    final accented = groupOf([
      person('sam', 'Sam', 0),
      person('zoe', 'Zoe', 1),
      person('elodie', 'Élodie', 2),
      person('eva', 'eva', 3),
      // Typed decomposed: "E" and a combining acute accent.
      person('emilie', 'E\u0301milie', 4),
      person('oyvind', 'Øyvind', 5),
      person('dana', 'Dana', 6),
    ]);
    expect(idsOf(crewRoster(accented, 'sam')), [
      'sam',
      'dana',
      'elodie',
      'emilie',
      'eva',
      'oyvind',
      'zoe',
    ]);
  });

  test('two people with one first name keep the order they joined in', () {
    final twins = groupOf([
      person('sam', 'Sam', 0),
      person('alex-2', 'Alex', 2),
      person('alex-1', 'alex', 1),
    ]);
    expect(idsOf(crewRoster(twins, 'sam')), ['sam', 'alex-1', 'alex-2']);

    final accents = groupOf([
      person('sam', 'Sam', 0),
      person('zoe-2', 'Zoë', 2),
      person('zoe-1', 'Zoe', 1),
    ]);
    expect(idsOf(crewRoster(accents, 'sam')), ['sam', 'zoe-1', 'zoe-2']);
  });

  test('just you is just you', () {
    final solo = groupOf([person('sam', 'Sam', 0)]);
    expect(idsOf(crewRoster(solo, 'sam')), ['sam']);
  });

  test('with nobody signed in, everyone by first name', () {
    expect(idsOf(crewRoster(group, null)), [
      'alex',
      'dana',
      'me',
      'sam',
      'tess',
    ]);
  });

  test('the group itself is left as it was', () {
    crewRoster(group, 'me');
    expect(idsOf(group.members), ['sam', 'tess', 'alex', 'me', 'dana']);
  });
}
