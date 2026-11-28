import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/setup/setup_stage.dart';
import 'package:rounds/core/setup/setup_status.dart';

const sam = 'sam-id';
const jordan = 'jordan-id';

SetupStage stageOf(String? person, AsyncValue<SetupStatus?> status) =>
    setupStageOf(personId: person, status: status);

AsyncValue<SetupStatus?> known({
  String person = sam,
  bool profile = true,
  String? group,
}) => AsyncData(
  SetupStatus(personId: person, hasProfile: profile, groupId: group),
);

void main() {
  test('nobody signed in is signed out, whatever is known', () {
    expect(stageOf(null, known()), SetupStage.signedOut);
    expect(stageOf(null, const AsyncLoading()), SetupStage.signedOut);
  });

  test('while it is looked up for the first time: checking', () {
    expect(stageOf(sam, const AsyncLoading()), SetupStage.checking);
  });

  test('a failed look-up: failed', () {
    final failed = AsyncValue<SetupStatus?>.error(
      Exception('offline'),
      StackTrace.empty,
    );
    expect(stageOf(sam, failed), SetupStage.failed);
  });

  test('no profile, no group, or both', () {
    expect(stageOf(sam, known(profile: false)), SetupStage.needsProfile);
    expect(stageOf(sam, known()), SetupStage.needsGroup);
    expect(stageOf(sam, known(group: 'g')), SetupStage.ready);
  });

  test('a status left from someone else is never read as yours', () {
    expect(stageOf(jordan, known(person: sam)), SetupStage.checking);
    expect(
      stageOf(jordan, known(person: sam, group: 'g')),
      SetupStage.checking,
    );
  });
}
