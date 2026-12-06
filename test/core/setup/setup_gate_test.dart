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
import 'package:rounds/features/home/saved/saved_plans_providers.dart';
import 'package:rounds/features/profile/profile_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_online_status.dart';
import '../../support/fake_profile_repository.dart';
import '../../support/fake_saved_plans_store.dart';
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
  }) {
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        crewRepositoryProvider.overrideWithValue(crew),
        savedPlansStoreProvider.overrideWithValue(savedPlans),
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
}) {
  final known = profiles ?? FakeProfileRepository();
  final gate = Gate(
    auth: auth,
    savedPlans: savedPlans ?? FakeSavedPlansStore(),
    online: online ?? FakeOnlineStatus(),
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

  test('a failed look-up with plans saved lets the person in on the saved '
      'group, and looks again once online (Sprint 15)', () async {
    final auth = FakeAuth.signedInAs(sam);
    final profiles = FakeProfileRepository.everyone()
      ..lookUpError = Exception('offline');
    final crew = FakeCrewRepository(caller: () => auth.current?.id);
    final sams = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    final saved = FakeSavedPlansStore();
    saved.plans[sam.id] = savedPlans(personId: sam.id, groupId: 'saved-g');
    final online = FakeOnlineStatus(online: false);
    final g = gateFor(
      auth,
      profiles: profiles,
      crew: crew,
      savedPlans: saved,
      online: online,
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
      saved.plans[sam.id] = savedPlans(personId: sam.id);
      final g = gateFor(
        FakeAuth.signedInAs(taylor),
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

  test('a look-up that lands on another group drops the saved plans, and '
      'the same group keeps them (Sprint 15)', () async {
    final auth = FakeAuth.signedInAs(sam);
    final crew = FakeCrewRepository(caller: () => auth.current?.id);
    final sams = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    final saved = FakeSavedPlansStore();
    saved.plans[sam.id] = savedPlans(personId: sam.id, groupId: 'left-g');
    final g = gateFor(
      auth,
      profiles: FakeProfileRepository.everyone(),
      crew: crew,
      savedPlans: saved,
    );
    await g.settled;
    await Future<void>.delayed(Duration.zero);
    expect(saved.plans, isNot(contains(sam.id)));
    expect(saved.cleared, [sam.id]);

    saved.plans[sam.id] = savedPlans(personId: sam.id, groupId: sams);
    saved.cleared.clear();
    await g.gate.retry();
    await Future<void>.delayed(Duration.zero);
    expect(saved.plans[sam.id]?.groupId, sams);
    expect(saved.cleared, isEmpty);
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
    saved.plans[sam.id] = savedPlans(personId: sam.id, groupId: 'group-1');

    g.gate.groupLeft();
    await Future<void>.delayed(Duration.zero);
    expect(saved.plans, isNot(contains(sam.id)));
    expect(g.stage, SetupStage.needsGroup);
  });
}
