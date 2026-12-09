import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/setup/first_arrival.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/setup/setup_status.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/groups/groups_providers.dart';
import 'package:rounds/features/home/saved/saved_plans_providers.dart';
import 'package:rounds/features/profile/profile_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_last_group_store.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_saved_groups_store.dart';
import '../../support/fake_saved_plans_store.dart';
import '../../support/group_rows.dart';
import '../../support/saved_plans_kit.dart';

final sam = testPeople[0];
final taylor = testPeople[6];

/// A container with the gate on fakes, and the stages it went through.
class Gate {
  Gate({
    required this.auth,
    required this.profiles,
    required this.crew,
    required this.savedPlans,
    required this.online,
    required this.lastGroup,
    required this.savedGroups,
  }) {
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        crewRepositoryProvider.overrideWithValue(crew),
        savedPlansStoreProvider.overrideWithValue(savedPlans),
        lastGroupStoreProvider.overrideWithValue(lastGroup),
        savedGroupsStoreProvider.overrideWithValue(savedGroups),
        onlineStatusProvider.overrideWithValue(online),
      ],
    );
    container.listen(
      setupStageProvider,
      (_, next) => stages.add(next),
      fireImmediately: true,
    );
  }

  final FakeAuth auth;
  final FakeProfileRepository profiles;
  final FakeCrewRepository crew;
  final FakeSavedPlansStore savedPlans;
  final FakeOnlineStatus online;
  final FakeLastGroupStore lastGroup;
  final FakeSavedGroupsStore savedGroups;
  late final ProviderContainer container;
  final stages = <SetupStage>[];

  SetupStage get stage => container.read(setupStageProvider);
  SetupGate get gate => container.read(setupGateProvider.notifier);
  Future<SetupStatus?> get settled => container.read(setupGateProvider.future);

  void dispose() => container.dispose();
}

Gate gateFor(
  FakeAuth auth, {
  FakeProfileRepository? profiles,
  FakeCrewRepository? crew,
  FakeSavedPlansStore? savedPlans,
  FakeOnlineStatus? online,
  FakeLastGroupStore? lastGroup,
  FakeSavedGroupsStore? savedGroups,
}) {
  final known = profiles ?? FakeProfileRepository();
  final gate = Gate(
    auth: auth,
    savedPlans: savedPlans ?? FakeSavedPlansStore(),
    online: online ?? FakeOnlineStatus(),
    lastGroup: lastGroup ?? FakeLastGroupStore(),
    savedGroups: savedGroups ?? FakeSavedGroupsStore(),
    profiles: known,
    crew:
        crew ??
        FakeCrewRepository(caller: () => auth.current?.id, profiles: known),
  );
  addTearDown(gate.dispose);
  return gate;
}

void main() {
  test(
    'signed out, the stage is signed out and nothing is looked up',
    () async {
      final g = gateFor(FakeAuth.signedOut());
      expect(await g.settled, isNull);
      expect(g.stage, SetupStage.signedOut);
      expect(g.profiles.lookUps, 0);
    },
  );

  test('a brand-new person checks, then needs a profile', () async {
    final g = gateFor(FakeAuth.signedInAs(taylor));
    expect(g.stage, SetupStage.checking);
    await g.settled;
    expect(g.stage, SetupStage.needsProfile);
  });

  test('a profile but no group needs a group', () async {
    final g = gateFor(
      FakeAuth.signedInAs(taylor),
      profiles: FakeProfileRepository(withProfile: [taylor.id]),
    );
    await g.settled;
    expect(g.stage, SetupStage.needsGroup);
    expect(g.container.read(currentGroupIdProvider), isNull);
  });

  test('a profile and a group is ready, with the group id', () async {
    final auth = FakeAuth.signedInAs(sam);
    final g = gateFor(
      auth,
      profiles: FakeProfileRepository.everyone(),
      crew: FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id),
    );
    await g.settled;
    expect(g.stage, SetupStage.ready);
    expect(g.container.read(currentGroupIdProvider), 'group-1');
  });

  test(
    'saving the profile moves on to the group, without looking again',
    () async {
      final g = gateFor(FakeAuth.signedInAs(taylor));
      await g.settled;
      final looked = g.profiles.lookUps;

      g.gate.profileSaved();
      expect(g.stage, SetupStage.needsGroup);
      expect(g.profiles.lookUps, looked);
    },
  );

  test(
    'entering a group moves on to the tabs and arms the first arrival',
    () async {
      final g = gateFor(
        FakeAuth.signedInAs(taylor),
        profiles: FakeProfileRepository(withProfile: [taylor.id]),
      );
      await g.settled;
      expect(g.container.read(firstArrivalProvider).pending, isFalse);

      g.gate.groupEntered('group-9');
      expect(g.stage, SetupStage.ready);
      expect(g.container.read(currentGroupIdProvider), 'group-9');
      final arrival = g.container.read(firstArrivalProvider);
      expect(arrival.take(), isTrue);
      expect(arrival.take(), isFalse, reason: 'it plays once');
    },
  );

  test('a failed look-up fails, and Try again looks again', () async {
    final profiles = FakeProfileRepository(withProfile: [taylor.id])
      ..lookUpError = Exception('offline');
    final g = gateFor(FakeAuth.signedInAs(taylor), profiles: profiles);
    await expectLater(g.settled, throwsException);
    expect(g.stage, SetupStage.failed);

    profiles.lookUpError = null;
    final retried = g.gate.retry();
    expect(g.stage, SetupStage.checking);
    await retried;
    expect(g.stage, SetupStage.needsGroup);
  });

  test('a failing group look-up fails too', () async {
    final auth = FakeAuth.signedInAs(sam);
    final crew = FakeCrewRepository(caller: () => auth.current?.id)
      ..lookUpError = Exception('offline');
    final g = gateFor(
      auth,
      profiles: FakeProfileRepository.everyone(),
      crew: crew,
    );
    await expectLater(g.settled, throwsException);
    expect(g.stage, SetupStage.failed);
  });

  testWidgets('a look-up that hangs gives up after LoadingTiming.giveUpAfter', (
    tester,
  ) async {
    final profiles = FakeProfileRepository()..hold = Completer<void>();
    final g = gateFor(FakeAuth.signedInAs(taylor), profiles: profiles);
    await tester.pump(LoadingTiming.giveUpAfter - const Duration(seconds: 1));
    expect(g.stage, SetupStage.checking);
    await tester.pump(const Duration(seconds: 1));
    expect(g.stage, SetupStage.failed);
    profiles.hold!.complete();
  });

  test('signing out and in as someone else looks them up afresh', () async {
    final auth = FakeAuth.signedInAs(sam);
    final profiles = FakeProfileRepository.everyone();
    final crew = FakeCrewRepository(caller: () => auth.current?.id);
    final sams = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    final g = gateFor(auth, profiles: profiles, crew: crew);
    await g.settled;
    expect(g.container.read(currentGroupIdProvider), sams);
    final arrival = g.container.read(firstArrivalProvider)..arm();

    auth.emit(null);
    await Future<void>.delayed(Duration.zero);
    expect(g.stage, SetupStage.signedOut);
    expect(g.container.read(currentGroupIdProvider), isNull);

    auth.emit(taylor);
    await Future<void>.delayed(Duration.zero);
    expect(g.stage, SetupStage.checking);
    await g.settled;
    expect(g.stage, SetupStage.needsGroup);
    expect(
      g.container.read(firstArrivalProvider),
      isNot(same(arrival)),
      reason: 'a fresh signal for each person',
    );
    expect(g.container.read(firstArrivalProvider).pending, isFalse);
  });

  test('a failed look-up with plans saved lets the person in on the last '
      'selected group, and looks again once online (Sprint 15; the last '
      'group since Sprint 16)', () async {
    final auth = FakeAuth.signedInAs(sam);
    final profiles = FakeProfileRepository.everyone()
      ..lookUpError = Exception('offline');
    final crew = FakeCrewRepository(caller: () => auth.current?.id);
    final sams = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    final saved = FakeSavedPlansStore();
    saved.put(savedPlans(personId: sam.id, groupId: 'saved-g'));
    final online = FakeOnlineStatus(online: false);
    final g = gateFor(
      auth,
      profiles: profiles,
      crew: crew,
      savedPlans: saved,
      online: online,
      lastGroup: FakeLastGroupStore({sam.id: 'saved-g'}),
    );

    final status = await g.settled;
    expect(status?.groupId, 'saved-g');
    expect(g.stage, SetupStage.ready);
    expect(g.container.read(currentGroupIdProvider), 'saved-g');

    // Still offline: nothing changes. Then online, it looks again, and the
    // look-up that lands wins.
    await Future<void>.delayed(Duration.zero);
    profiles.lookUpError = null;
    online.online = true;
    await Future<void>.delayed(Duration.zero);
    expect(g.stage, SetupStage.ready, reason: 'the saved group stays');
    await g.settled;
    expect(g.container.read(currentGroupIdProvider), sams);
  });

  test(
    'a failed look-up with only someone else\'s plans saved fails',
    () async {
      final profiles = FakeProfileRepository(withProfile: [taylor.id])
        ..lookUpError = Exception('offline');
      final saved = FakeSavedPlansStore();
      saved.put(savedPlans(personId: sam.id));
      final g = gateFor(
        FakeAuth.signedInAs(taylor),
        lastGroup: FakeLastGroupStore({taylor.id: 'g1', sam.id: 'g1'}),
        profiles: profiles,
        savedPlans: saved,
        online: FakeOnlineStatus(online: false),
      );
      await expectLater(g.settled, throwsException);
      expect(g.stage, SetupStage.failed);
    },
  );

  test('saved plans that can\'t be read count as none', () async {
    final profiles = FakeProfileRepository(withProfile: [taylor.id])
      ..lookUpError = Exception('offline');
    final saved = FakeSavedPlansStore()..failure = Exception('no disk');
    final g = gateFor(
      FakeAuth.signedInAs(taylor),
      profiles: profiles,
      savedPlans: saved,
    );
    await expectLater(g.settled, throwsException);
    expect(g.stage, SetupStage.failed);
  });

  test('a look-up without a group the phone knew drops its saved plans, '
      'and a group still theirs keeps them (Sprint 15; per group since '
      'Sprint 16)', () async {
    final auth = FakeAuth.signedInAs(sam);
    final crew = FakeCrewRepository(caller: () => auth.current?.id);
    final sams = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    final saved = FakeSavedPlansStore();
    saved.put(savedPlans(personId: sam.id, groupId: 'left-g'));
    saved.put(savedPlans(personId: sam.id, groupId: sams));
    final g = gateFor(
      auth,
      profiles: FakeProfileRepository.everyone(),
      crew: crew,
      savedPlans: saved,
      lastGroup: FakeLastGroupStore({sam.id: 'left-g'}),
    );
    await g.settled;
    await Future<void>.delayed(Duration.zero);
    expect(saved.of(sam.id, 'left-g'), isNull);
    expect(saved.clearedGroups, [(personId: sam.id, groupId: 'left-g')]);

    saved.clearedGroups.clear();
    await g.gate.retry();
    await Future<void>.delayed(Duration.zero);
    expect(saved.of(sam.id, sams)?.groupId, sams);
    expect(saved.clearedGroups, isEmpty);
  });

  test('leaving the group drops the saved plans, so it never opens again '
      'offline (Sprint 15)', () async {
    final auth = FakeAuth.signedInAs(sam);
    final saved = FakeSavedPlansStore();
    final g = gateFor(
      auth,
      profiles: FakeProfileRepository.everyone(),
      crew: FakeCrewRepository.allInOneGroup(caller: () => auth.current?.id),
      savedPlans: saved,
    );
    await g.settled;
    saved.put(savedPlans(personId: sam.id, groupId: 'group-1'));

    g.gate.groupLeft('group-1');
    await Future<void>.delayed(Duration.zero);
    expect(saved.of(sam.id, 'group-1'), isNull);
    expect(g.stage, SetupStage.needsGroup);
  });

  group('several groups (Sprint 16)', () {
    /// Sam in three groups, joined in order: one, two, three.
    ({Gate g, List<String> ids}) samInThree({
      FakeLastGroupStore? lastGroup,
      FakeSavedPlansStore? savedPlans,
    }) {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository(caller: () => auth.current?.id);
      final ids = [
        for (final name in ['One', 'Two', 'Three'])
          crew.addGroup(name: name, members: [sam.id]),
      ];
      final g = gateFor(
        auth,
        profiles: FakeProfileRepository.everyone(),
        crew: crew,
        lastGroup: lastGroup,
        savedPlans: savedPlans,
      );
      return (g: g, ids: ids);
    }

    test('the look-up keeps the last selected group', () async {
      final last = FakeLastGroupStore({sam.id: 'group-2'});
      final world = samInThree(lastGroup: last);
      final status = await world.g.settled;
      expect(status?.groupIds, world.ids);
      expect(status?.groupId, 'group-2');
      expect(world.g.container.read(currentGroupIdProvider), 'group-2');
    });

    test('the last group gone, the first joined is selected', () async {
      final last = FakeLastGroupStore({sam.id: 'group-9'});
      final world = samInThree(lastGroup: last);
      expect((await world.g.settled)?.groupId, 'group-1');
      await Future<void>.delayed(Duration.zero);
      expect(last.groups[sam.id], 'group-1');
    });

    test('selecting a group selects it and keeps it for next time', () async {
      final last = FakeLastGroupStore();
      final world = samInThree(lastGroup: last);
      await world.g.settled;
      world.g.gate.groupSelected('group-3');
      expect(world.g.container.read(currentGroupIdProvider), 'group-3');
      await Future<void>.delayed(Duration.zero);
      expect(last.groups[sam.id], 'group-3');

      await world.g.gate.retry();
      expect(world.g.container.read(currentGroupIdProvider), 'group-3');
    });

    test('entering another group adds it and selects it', () async {
      final last = FakeLastGroupStore();
      final world = samInThree(lastGroup: last);
      await world.g.settled;
      world.g.gate.groupEntered('group-4');
      final status = world.g.container.read(setupGateProvider).value;
      expect(status?.groupIds, [...world.ids, 'group-4']);
      expect(status?.groupId, 'group-4');
      expect(world.g.container.read(firstArrivalProvider).pending, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(last.groups[sam.id], 'group-4');
    });

    test('leaving the selected group selects the first that remains, and '
        'drops only its saved plans', () async {
      final saved = FakeSavedPlansStore();
      final world = samInThree(
        lastGroup: FakeLastGroupStore({sam.id: 'group-2'}),
        savedPlans: saved,
      );
      await world.g.settled;
      saved.put(savedPlans(personId: sam.id, groupId: 'group-1'));
      saved.put(savedPlans(personId: sam.id, groupId: 'group-2'));

      world.g.gate.groupLeft('group-2');
      expect(world.g.stage, SetupStage.ready);
      final status = world.g.container.read(setupGateProvider).value;
      expect(status?.groupIds, ['group-1', 'group-3']);
      expect(status?.groupId, 'group-1');
      await Future<void>.delayed(Duration.zero);
      expect(saved.of(sam.id, 'group-2'), isNull);
      expect(saved.of(sam.id, 'group-1'), isNotNull);
    });

    test('leaving another group keeps the selected one', () async {
      final world = samInThree(
        lastGroup: FakeLastGroupStore({sam.id: 'group-3'}),
      );
      await world.g.settled;
      world.g.gate.groupLeft('group-1');
      expect(world.g.container.read(currentGroupIdProvider), 'group-3');
    });

    test('leaving the last group goes to Join or start', () async {
      final auth = FakeAuth.signedInAs(sam);
      final crew = FakeCrewRepository(caller: () => auth.current?.id);
      final only = crew.addGroup(name: 'One', members: [sam.id]);
      final g = gateFor(
        auth,
        profiles: FakeProfileRepository.everyone(),
        crew: crew,
      );
      await g.settled;
      g.gate.groupLeft(only);
      expect(g.stage, SetupStage.needsGroup);
      expect(g.container.read(currentGroupIdProvider), isNull);
    });

    test(
      'groups found on the server keep the selection while it remains',
      () async {
        final world = samInThree(
          lastGroup: FakeLastGroupStore({sam.id: 'group-2'}),
        );
        await world.g.settled;
        world.g.gate.groupsFound(['group-1', 'group-2', 'group-5']);
        expect(world.g.container.read(currentGroupIdProvider), 'group-2');
        world.g.gate.groupsFound(['group-3']);
        expect(world.g.container.read(currentGroupIdProvider), 'group-3');
        world.g.gate.groupsFound(const []);
        expect(world.g.stage, SetupStage.needsGroup);
      },
    );

    test('offline, the last group opens on its saved plans, with the saved '
        'groups list', () async {
      final auth = FakeAuth.signedInAs(sam);
      final saved = FakeSavedPlansStore()
        ..put(savedPlans(personId: sam.id, groupId: 'g2'));
      final groups = FakeSavedGroupsStore();
      groups.lists[sam.id] = [
        for (final id in ['g1', 'g2']) groupRow(id),
      ];
      final g = gateFor(
        auth,
        profiles: FakeProfileRepository.everyone()
          ..lookUpError = Exception('offline'),
        savedPlans: saved,
        online: FakeOnlineStatus(online: false),
        lastGroup: FakeLastGroupStore({sam.id: 'g2'}),
        savedGroups: groups,
      );
      final status = await g.settled;
      expect(status?.groupIds, ['g1', 'g2']);
      expect(status?.groupId, 'g2');
    });
  });
}
