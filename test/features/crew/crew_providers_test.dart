import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/crew/crew_providers.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';

void main() {
  late FakeClock clock;
  late FakeCrewRepository crew;
  late ProviderContainer container;
  late String usuals;

  setUp(() {
    clock = FakeClock(testToday);
    crew = FakeCrewRepository(caller: () => testPeople.first.id, clock: clock);
    usuals = crew.addGroup(
      name: 'The Usuals',
      members: [testPeople[0].id, testPeople[1].id],
    );
    container = ProviderContainer(
      overrides: [crewRepositoryProvider.overrideWithValue(crew)],
    );
    addTearDown(container.dispose);
  });

  test('the group loads with its members, the owner first', () async {
    container.listen(crewGroupProvider(usuals), (_, _) {});
    final group = await container.read(crewGroupProvider(usuals).future);
    expect(group.name, 'The Usuals');
    expect(group.members.map((m) => m.firstName), ['Sam', 'Jordan']);
    expect(group.members.first.isOwner, isTrue);
  });

  test('a pull down shows a friend who joined since', () async {
    container.listen(crewGroupProvider(usuals), (_, _) {});
    await container.read(crewGroupProvider(usuals).future);
    crew.addMember(usuals, testPeople[2].id);

    final fresh = await container.refresh(crewGroupProvider(usuals).future);
    expect(fresh.members.map((m) => m.firstName), ['Sam', 'Jordan', 'Alex']);
  });

  test(
    'a failed pull down throws, and what was on screen is still there',
    () async {
      container.listen(crewGroupProvider(usuals), (_, _) {});
      await container.read(crewGroupProvider(usuals).future);
      crew.groupError = Exception('offline');

      await expectLater(
        container.refresh(crewGroupProvider(usuals).future),
        throwsException,
      );
      final state = container.read(crewGroupProvider(usuals));
      expect(state.hasError, isTrue);
      expect(state.value?.name, 'The Usuals');
    },
  );

  test('a failed first load is an error with nothing to show, and is not '
      'tried again by itself', () async {
    crew.groupError = Exception('offline');
    container.listen(crewGroupProvider(usuals), (_, _) {});
    await expectLater(
      container.read(crewGroupProvider(usuals).future),
      throwsException,
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(crew.groupReads, 1);
    expect(container.read(crewGroupProvider(usuals)).hasValue, isFalse);
  });

  test('the invite is the live one, or a fresh one good for 7 days', () async {
    container.listen(groupInviteProvider(usuals), (_, _) {});
    final invite = await container.read(groupInviteProvider(usuals).future);
    expect(invite.code, hasLength(6));
    expect(invite.expiresAt, crew.now.add(const Duration(days: 7)));
    expect(await container.refresh(groupInviteProvider(usuals).future), invite);
  });

  test('an invite that ran out is replaced', () async {
    container.listen(groupInviteProvider(usuals), (_, _) {});
    final first = await container.read(groupInviteProvider(usuals).future);
    clock.current = first.expiresAt.add(const Duration(minutes: 1));

    final next = await container.refresh(groupInviteProvider(usuals).future);
    expect(next.code, isNot(first.code));
    expect(crew.invites[first.code]!.revoked, isTrue);
  });
}
