// Join or start a group's state on fakes: what a join or start sends, what
// each refusal says and under which field, a second look when the server
// says already in a group or no profile, the server out of reach, a key on
// an empty field, a field edited while its try waits, and telling the
// setup gate when it works.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/config/limits_providers.dart';
import 'package:rounds/core/config/name_limits.dart';
import 'package:rounds/core/setup/first_arrival.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/features/crew/crew_failure.dart';
import 'package:rounds/features/crew/crew_providers.dart';
import 'package:rounds/features/join/join_or_start_controller.dart';
import 'package:rounds/features/join/join_or_start_form.dart';
import 'package:rounds/features/join/join_try.dart';
import 'package:rounds/features/profile/profile_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_crew_repository.dart';
import '../../support/fake_limits_repository.dart';
import '../../support/fake_profile_repository.dart';

final sam = testPeople[0];
final taylor = testPeople[6];

/// Taylor, with a profile unless [withProfile] is false and in no group,
/// and Sam's group "The Usuals" with the live code K7Q2XM and the expired
/// code W4H9JC.
class World {
  World({bool withProfile = true, FakeLimitsRepository? limits})
    : limits = limits ?? FakeLimitsRepository() {
    profiles = FakeProfileRepository(
      withProfile: [sam.id, if (withProfile) taylor.id],
    );
    crew = JoinTestCrew(caller: () => auth.current?.id, profiles: profiles);
    samsGroup = crew.addGroup(name: 'The Usuals', members: [sam.id]);
    crew
      ..addInvite(samsGroup, 'K7Q2XM', expiresAt: testToday.add(_week))
      ..addInvite(
        samsGroup,
        'W4H9JC',
        expiresAt: testToday.subtract(const Duration(days: 1)),
      );
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        profileRepositoryProvider.overrideWithValue(profiles),
        crewRepositoryProvider.overrideWithValue(crew),
        limitsRepositoryProvider.overrideWithValue(this.limits),
      ],
    );
    // Keep the screen's state alive, as the open screen does.
    container.listen(joinOrStartProvider, (_, _) {});
  }

  static const _week = Duration(days: 7);

  final auth = FakeAuth.signedInAs(taylor);
  final FakeLimitsRepository limits;
  late final FakeProfileRepository profiles;
  late final JoinTestCrew crew;
  late final String samsGroup;
  late final ProviderContainer container;

  JoinOrStartController get form =>
      container.read(joinOrStartProvider.notifier);
  JoinOrStartForm get state => container.read(joinOrStartProvider);
  SetupStage get stage => container.read(setupStageProvider);

  /// The gate has looked, and the limits are read, as when the screen is
  /// open.
  Future<void> ready() async {
    await container.read(setupGateProvider.future);
    try {
      await container.read(nameLimitsProvider.future);
    } on Object {
      // A screen whose limits couldn't be read still works.
    }
  }

  void dispose() => container.dispose();
}

Future<World> worldFor({
  bool withProfile = true,
  FakeLimitsRepository? limits,
}) async {
  final world = World(withProfile: withProfile, limits: limits);
  addTearDown(world.dispose);
  await world.ready();
  return world;
}

void main() {
  group('joining', () {
    test('sends the code as typed, tells the gate, and arms the first '
        'arrival', () async {
      final world = await worldFor();
      expect(world.stage, SetupStage.needsGroup);
      world.form.codeChanged('k7q-2xm');

      expect(await world.form.submit(), isNull);

      expect(world.crew.joinedWith, ['k7q-2xm']);
      expect(world.crew.groupOf(taylor.id), world.samsGroup);
      expect(world.stage, SetupStage.ready);
      expect(world.container.read(currentGroupIdProvider), world.samsGroup);
      expect(world.container.read(firstArrivalProvider).pending, isTrue);
      // The button keeps working while the gate moves the screen away.
      expect(world.state.working, const JoinTry.join('k7q-2xm'));
    });

    final refusals = {
      'a code no invite has': ('7Q2X', CodeProblem.notFound),
      'an expired code': ('w4h9jc', CodeProblem.expired),
    };
    for (final MapEntry(key: what, value: (code, problem))
        in refusals.entries) {
      test('$what says so under the code field', () async {
        final world = await worldFor();
        world.form.codeChanged(code);

        expect(await world.form.submit(), isNull);

        expect(world.state.codeProblem, problem);
        expect(world.state.codeTries, 1);
        expect(world.state.working, isNull);
        expect(world.stage, SetupStage.needsGroup);
      });
    }

    test('too many wrong codes says so under the code field', () async {
      final world = await worldFor();
      world.crew.joinFailure = const CrewFailure(CrewProblem.tooManyCodeTries);
      world.form.codeChanged('K7Q2XM');

      expect(await world.form.submit(), isNull);

      expect(world.state.codeProblem, CodeProblem.tooManyTries);
      expect(world.state.codeTries, 1);
      expect(world.state.working, isNull);
      expect(world.stage, SetupStage.needsGroup);
    });

    test('already in a group (RD003, gone since Sprint 16), with no group on '
        'a second look, is a try that didn\'t go through, not a field '
        'line', () async {
      final world = await worldFor();
      world.crew.joinFailure = const CrewFailure(CrewProblem.alreadyInGroup);
      world.form.codeChanged('K7Q2XM');

      final unreached = await world.form.submit();

      expect(unreached, const JoinTry.join('K7Q2XM'));
      expect(world.state.codeProblem, isNull);
      expect(world.state.working, isNull);
      expect(world.stage, SetupStage.needsGroup);
    });

    test('already in a group, when the second look can\'t be made, is a try '
        'that didn\'t go through', () async {
      final world = await worldFor();
      // A server before Sprint 16 still refuses a second group (RD003).
      world.crew
        ..addGroup(name: 'Book club', members: [taylor.id])
        ..joinFailure = const CrewFailure(CrewProblem.alreadyInGroup)
        ..lookUpError = Exception('offline');
      world.form.codeChanged('K7Q2XM');

      final unreached = await world.form.submit();

      expect(unreached, const JoinTry.join('K7Q2XM'));
      expect(world.state.codeProblem, isNull);
      expect(world.stage, SetupStage.needsGroup);
    });

    test('already in a group, in fact: their group reaches the gate, as if '
        'the join had worked', () async {
      final world = await worldFor();
      final bookClub = world.crew.addGroup(
        name: 'Book club',
        members: [taylor.id],
      );
      // A server before Sprint 16 still refuses a second group (RD003).
      world.crew.joinFailure = const CrewFailure(CrewProblem.alreadyInGroup);
      world.form.codeChanged('K7Q2XM');

      expect(await world.form.submit(), isNull);

      expect(world.state.codeProblem, isNull);
      expect(world.stage, SetupStage.ready);
      expect(world.container.read(currentGroupIdProvider), bookClub);
      expect(world.container.read(firstArrivalProvider).pending, isTrue);
    });

    test('no profile, in fact: the gate looks again and sends them to Your '
        'profile, with nothing under the field', () async {
      final world = await worldFor(withProfile: false);
      final looks = world.profiles.lookUps;
      world.form.codeChanged('K7Q2XM');

      expect(await world.form.submit(), isNull);

      expect(world.profiles.lookUps, looks + 1);
      expect(world.stage, SetupStage.needsProfile);
      expect(world.state.codeProblem, isNull);
      // The button keeps working while the router moves the screen away.
      expect(world.state.working, const JoinTry.join('K7Q2XM'));
    });

    test('no profile, while the gate finds one, says so under the code '
        'field', () async {
      final world = await worldFor();
      world.crew.joinFailure = const CrewFailure(CrewProblem.noProfile);
      world.form.codeChanged('K7Q2XM');

      await world.form.submit();

      expect(world.state.codeProblem, CodeProblem.noProfile);
      expect(world.state.working, isNull);
      expect(world.stage, SetupStage.needsGroup);
    });

    test('each try that fails is counted, so the field shakes again', () async {
      final world = await worldFor();
      world.form.codeChanged('7Q2X');
      await world.form.submit();
      await world.form.submit();
      expect(world.state.codeTries, 2);

      world.form.codeChanged('7Q2XM');
      expect(world.state.codeProblem, isNull);
    });

    for (final failure in [
      const CrewFailure(CrewProblem.unreachable),
      const CrewFailure(CrewProblem.notAMember),
      Exception('offline'),
    ]) {
      test(
        '$failure hands the try back for a toast, keeping the code',
        () async {
          final world = await worldFor();
          world.crew.joinError = failure;
          world.form.codeChanged('K7Q2XM');

          expect(await world.form.submit(), const JoinTry.join('K7Q2XM'));

          expect(world.state.working, isNull);
          expect(world.state.codeProblem, isNull);
          expect(world.state.code, 'K7Q2XM');
          expect(world.stage, SetupStage.needsGroup);
        },
      );
    }
  });

  group('starting', () {
    test('sends the name trimmed and tells the gate', () async {
      final world = await worldFor();
      world.form.groupNameChanged('  Friendsgiving crew ');

      expect(await world.form.submit(), isNull);

      expect(world.crew.started, ['Friendsgiving crew']);
      expect(world.stage, SetupStage.ready);
      expect(world.container.read(firstArrivalProvider).pending, isTrue);
    });

    test('a name past the limit says so without asking the server', () async {
      final world = await worldFor(
        limits: FakeLimitsRepository(
          limits: const NameLimits(firstName: 40, groupName: 12, circleName: 40),
        ),
      );
      world.form.groupNameChanged('Thirteen chrs');

      expect(await world.form.submit(), isNull);

      expect(world.state.groupNameProblem, GroupNameProblem.tooLong);
      expect(world.crew.started, isEmpty);
    });

    test('a name the server refuses says so; too long only once the limit '
        'is known', () async {
      final world = await worldFor(
        limits: FakeLimitsRepository()..error = Exception('offline'),
      );
      world.form.groupNameChanged('A' * 41);

      await world.form.submit();

      expect(world.crew.started, hasLength(1));
      expect(world.state.groupNameProblem, GroupNameProblem.refused);
    });

    test('no profile says so under the name, when a second look doesn\'t '
        'explain it; already in a group (RD003, gone since Sprint 16) is a '
        'try that didn\'t go through', () async {
      final inOne = await worldFor();
      inOne.crew.startFailure = const CrewFailure(CrewProblem.alreadyInGroup);
      inOne.form.groupNameChanged('The Usuals');
      final unreached = await inOne.form.submit();
      expect(unreached, const JoinTry.start('The Usuals'));
      expect(inOne.state.groupNameProblem, isNull);

      final noProfile = await worldFor();
      noProfile.crew.startFailure = const CrewFailure(CrewProblem.noProfile);
      noProfile.form.groupNameChanged('The Usuals');
      await noProfile.form.submit();
      expect(noProfile.state.groupNameProblem, GroupNameProblem.noProfile);
    });

    test('already in a group, in fact: their group reaches the gate', () async {
      final world = await worldFor();
      final bookClub = world.crew.addGroup(
        name: 'Book club',
        members: [taylor.id],
      );
      // A server before Sprint 16 still refuses a second group (RD003).
      world.crew.startFailure = const CrewFailure(CrewProblem.alreadyInGroup);
      world.form.groupNameChanged('The Usuals');

      expect(await world.form.submit(), isNull);

      expect(world.state.groupNameProblem, isNull);
      expect(world.container.read(currentGroupIdProvider), bookClub);
      expect(world.container.read(firstArrivalProvider).pending, isTrue);
    });

    test('no profile, in fact: the gate sends them to Your profile', () async {
      final world = await worldFor(withProfile: false);
      world.form.groupNameChanged('The Usuals');

      expect(await world.form.submit(), isNull);

      expect(world.stage, SetupStage.needsProfile);
      expect(world.state.groupNameProblem, isNull);
    });

    test('out of reach hands the try back with its name', () async {
      final world = await worldFor();
      world.crew.startFailure = const CrewFailure(CrewProblem.unreachable);
      world.form.groupNameChanged('The Usuals');

      expect(await world.form.submit(), const JoinTry.start('The Usuals'));
      expect(world.state.groupNameProblem, isNull);
    });
  });

  test('with nothing typed, submit does nothing', () async {
    final world = await worldFor();
    expect(await world.form.submit(), isNull);
    expect(world.crew.joinedWith, isEmpty);
    expect(world.crew.started, isEmpty);
  });

  test('a second tap while one try waits sends nothing more', () async {
    final world = await worldFor();
    world.form.codeChanged('K7Q2XM');
    final first = world.form.submit();
    expect(world.state.working, const JoinTry.join('K7Q2XM'));
    await world.form.submit();
    await first;
    expect(world.crew.joinedWith, ['K7Q2XM']);
  });

  test('a field\'s keyboard key does that field\'s action, even when the '
      'other was edited last', () async {
    final world = await worldFor();
    world.form
      ..codeChanged('K7Q2XM')
      ..groupNameChanged('The Usuals');
    expect(world.state.next, const JoinTry.start('The Usuals'));

    await world.form.submit(from: JoinField.code);

    expect(world.crew.joinedWith, ['K7Q2XM']);
    expect(world.crew.started, isEmpty);
  });

  group('a keyboard key on an empty field sends nothing', () {
    test('the code field\'s key with only a name typed doesn\'t start '
        'it', () async {
      final world = await worldFor();
      world.form.groupNameChanged('The Usuals');

      expect(await world.form.submit(from: JoinField.code), isNull);

      expect(world.crew.started, isEmpty);
      expect(world.crew.joinedWith, isEmpty);
      expect(world.state.working, isNull);
      expect(world.stage, SetupStage.needsGroup);
      // The button still offers the start.
      expect(world.state.next, const JoinTry.start('The Usuals'));
    });

    test(
      'the name field\'s key with only a code typed doesn\'t join',
      () async {
        final world = await worldFor();
        world.form.codeChanged('K7Q2XM');

        expect(await world.form.submit(from: JoinField.groupName), isNull);

        expect(world.crew.joinedWith, isEmpty);
        expect(world.crew.started, isEmpty);
        expect(world.stage, SetupStage.needsGroup);
        expect(world.state.next, const JoinTry.join('K7Q2XM'));
      },
    );

    test('nor do spaces and hyphens alone in the code field', () async {
      final world = await worldFor();
      world.form
        ..groupNameChanged('The Usuals')
        ..codeChanged(' - ');

      await world.form.submit(from: JoinField.code);

      expect(world.crew.started, isEmpty);
    });
  });

  test('a bug in the try isn\'t passed off as the server out of reach: it '
      'is let through, with the button back', () async {
    final world = await worldFor();
    world.crew.joinError = StateError('a bug');
    world.form.codeChanged('K7Q2XM');

    await expectLater(world.form.submit(), throwsStateError);

    expect(world.state.working, isNull);
    expect(world.state.codeProblem, isNull);
  });

  group('a field edited while its try waits', () {
    test('doesn\'t get the old code\'s error', () async {
      final world = await worldFor();
      world.crew.hold = Completer();
      world.form.codeChanged('7Q2X');
      final pending = world.form.submit();
      world.form.codeChanged('7Q2XM');

      world.crew.hold!.complete();
      expect(await pending, isNull);

      expect(world.state.codeProblem, isNull);
      expect(world.state.codeTries, 0);
      expect(world.state.working, isNull);
      expect(world.state.code, '7Q2XM');
    });

    test('doesn\'t get the old name\'s error', () async {
      final world = await worldFor();
      world.crew
        ..hold = Completer()
        ..startFailure = const CrewFailure(CrewProblem.nameRefused);
      world.form.groupNameChanged('The Usuals');
      final pending = world.form.submit();
      world.form.groupNameChanged('The Usuals 2');

      world.crew.hold!.complete();
      await pending;

      expect(world.state.groupNameProblem, isNull);
      expect(world.state.working, isNull);
    });

    test('out of reach: the try handed back is the one sent, and sending it '
        'again sends that one', () async {
      final world = await worldFor();
      world.crew
        ..hold = Completer()
        ..startFailure = const CrewFailure(CrewProblem.unreachable);
      world.form.groupNameChanged('The Usuals');
      final pending = world.form.submit();
      world.form.groupNameChanged('Book club');

      world.crew.hold!.complete();
      final unreached = await pending;
      expect(unreached, const JoinTry.start('The Usuals'));

      world.crew.startFailure = null;
      expect(await world.form.send(unreached!), isNull);
      expect(world.crew.started, ['The Usuals', 'The Usuals']);
      expect(world.stage, SetupStage.ready);
    });
  });
}

/// The fake crew, whose join can also fail with something that isn't a
/// [CrewFailure].
class JoinTestCrew extends FakeCrewRepository {
  JoinTestCrew({required super.caller, super.profiles});

  Object? joinError;

  @override
  Future<String> joinGroup(String code) async {
    final error = joinError;
    if (error != null) throw error;
    return super.joinGroup(code);
  }
}
