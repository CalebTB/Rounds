// The fake crew the screen tests lean on keeps the server's rules: only a
// member reads a group, no two invites share a code, a name over the limit
// is refused, and invites run out by the clock it is given.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/crew/crew_failure.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';

Matcher failsWith(CrewProblem problem) =>
    throwsA(isA<CrewFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  final sam = testPeople[0].id;
  final jordan = testPeople[1].id;
  final alex = testPeople[2].id;

  test('only a member reads a group, as on the server', () async {
    var caller = sam;
    final crew = FakeCrewRepository(caller: () => caller);
    final usuals = crew.addGroup(name: 'The Usuals', members: [sam, jordan]);

    expect((await crew.group(usuals)).name, 'The Usuals');
    caller = alex;
    await expectLater(crew.group(usuals), failsWith(CrewProblem.notAMember));
    await expectLater(
      crew.group('no-such-group'),
      failsWith(CrewProblem.notAMember),
    );
  });

  test('every fresh code is one no invite has yet, from the invite '
      'alphabet', () async {
    final clock = FakeClock(testToday);
    final people = [for (final person in testPeople) person.id];
    var caller = people.first;
    final crew = FakeCrewRepository(caller: () => caller, clock: clock);
    final codes = <String>{};
    for (final person in people) {
      final group = crew.addGroup(name: 'Group of $person', members: [person]);
      caller = person;
      codes.add((await crew.invite(group)).code);
      // Run each one out and ask again, so the codes go past the first few.
      clock.current = clock.current.add(const Duration(days: 8));
      codes.add((await crew.invite(group)).code);
    }
    expect(codes, hasLength(people.length * 2));
    for (final code in codes) {
      expect(code, matches(RegExp(r'^[23456789ABCDEFGHJKMNPQRSTUVWXYZ]{6}$')));
    }
  });

  test('a group name over the limit is refused, counted in code '
      'points', () async {
    final crew = FakeCrewRepository(caller: () => sam)..groupNameMax = 4;
    await expectLater(
      crew.startGroup('Usuals'),
      failsWith(CrewProblem.nameRefused),
    );
    expect(await crew.startGroup(' Crew '), isNotEmpty);
  });

  test('an invite runs out by the clock it is given', () async {
    final clock = FakeClock(testToday);
    var caller = sam;
    final crew = FakeCrewRepository(caller: () => caller, clock: clock);
    final usuals = crew.addGroup(name: 'The Usuals', members: [sam]);
    final invite = await crew.invite(usuals);
    expect(invite.expiresAt, testToday.add(const Duration(days: 7)));

    clock.current = invite.expiresAt;
    caller = jordan;
    await expectLater(
      crew.joinGroup(invite.code),
      failsWith(CrewProblem.codeExpired),
    );
  });
}
