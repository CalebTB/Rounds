// The signed-in person's groups for the group selector (Sprint 16): read
// from `my_groups()`, saved on the phone, served from there offline, read
// again when the groups change, and muted with the switch moving at once.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/features/crew/crew_group.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/groups/groups_providers.dart';
import 'package:rounds/features/groups/my_groups.dart';
import 'package:rounds/features/profile/profile_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_groups_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_saved_groups_store.dart';
import '../../support/group_rows.dart';

final sam = testPeople[0];
final jordan = testPeople[1];

class World {
  World({bool online = true}) {
    crew = FakeCrewRepository(caller: () => auth.current?.id);
    usuals = crew.addGroup(name: 'The Usuals', members: [sam.id, jordan.id]);
    climbers = crew.addGroup(name: 'Climbers', members: [jordan.id, sam.id]);
    groups = FakeGroupsRepository(crew, caller: () => auth.current?.id);
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(
          FakeProfileRepository.everyone(),
        ),
        crewRepositoryProvider.overrideWithValue(crew),
        groupsRepositoryProvider.overrideWithValue(groups),
        savedGroupsStoreProvider.overrideWithValue(saved),
        onlineStatusProvider.overrideWithValue(
          FakeOnlineStatus(online: online),
        ),
      ],
    );
    addTearDown(container.dispose);
    container.listen(myGroupsProvider, (_, _) {});
  }

  final auth = FakeAuth.signedInAs(sam);
  final saved = FakeSavedGroupsStore();
  late final FakeCrewRepository crew;
  late final FakeGroupsRepository groups;
  late final ProviderContainer container;
  late final String usuals;
  late final String climbers;

  Future<List<String>> ids() async => [
    for (final group in await container.read(myGroupsProvider.future))
      group.groupId,
  ];
}

void main() {
  test('lists the groups oldest joined first, with role and owner, and '
      'saves the list on the phone', () async {
    final world = World();
    final groups = await world.container.read(myGroupsProvider.future);
    expect([for (final g in groups) g.name], ['The Usuals', 'Climbers']);
    expect(groups.first.role, CrewRole.owner);
    expect(groups.last.ownerName, jordan.firstName);
    expect(groups.first.memberCount, 2);
    await Future<void>.delayed(Duration.zero);
    expect(world.saved.lists[sam.id], groups);
  });

  test('offline, the list saved on the phone is served', () async {
    final world = World(online: false);
    world.saved.lists[sam.id] = [groupRow('kept')];
    world.groups.failure = Exception('offline');
    expect(await world.ids(), ['kept']);
  });

  test('offline with nothing saved, it fails', () async {
    final world = World(online: false);
    world.groups.failure = Exception('offline');
    await expectLater(
      world.container.read(myGroupsProvider.future),
      throwsException,
    );
  });

  test('a group entered or left reads the list again', () async {
    final world = World();
    await world.container.read(setupGateProvider.future);
    expect(await world.ids(), [world.usuals, world.climbers]);

    final third = world.crew.addGroup(name: 'Book club', members: [sam.id]);
    world.container.read(setupGateProvider.notifier).groupEntered(third);
    expect(await world.ids(), [world.usuals, world.climbers, third]);

    world.crew.removeElsewhere(world.usuals, sam.id);
    world.container.read(setupGateProvider.notifier).groupLeft(world.usuals);
    expect(await world.ids(), [world.climbers, third]);
  });

  test('muting moves at once, and moves back when it fails', () async {
    final world = World();
    await world.container.read(myGroupsProvider.future);
    final notifier = world.container.read(myGroupsProvider.notifier);

    final muting = notifier.setMuted(world.climbers, true);
    expect(world.container.read(myGroupsProvider).value?.last.muted, isTrue);
    await muting;
    expect(world.groups.mutes, [(groupId: world.climbers, muted: true)]);
    final reread = await world.container.read(myGroupsProvider.future);
    expect(reread.last.muted, isTrue);

    world.groups.muteFailure = Exception('offline');
    await expectLater(
      notifier.setMuted(world.climbers, false),
      throwsException,
    );
    expect(world.container.read(myGroupsProvider).value?.last.muted, isTrue);
  });
}
