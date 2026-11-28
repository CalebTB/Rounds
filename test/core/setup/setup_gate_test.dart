import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/setup/first_arrival.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/setup/setup_status.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/profile/profile_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_profile_repository.dart';

final sam = testPeople[0];
final taylor = testPeople[6];

/// A container with the gate on fakes, and the stages it went through.
class Gate {
  Gate({required this.auth, required this.profiles, required this.crew}) {
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        crewRepositoryProvider.overrideWithValue(crew),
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
}) {
  final known = profiles ?? FakeProfileRepository();
  final gate = Gate(
    auth: auth,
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
}
