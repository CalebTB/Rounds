// "Are you in?" behind the Secret Santa screen, as the RSVP: a pick shows
// at once, in the answer and in who's in so far, saves behind it in the
// order picks were made, puts back the last saved answer when a save
// fails, and reads the Secret Santa again once one lands, or once the
// server says names were drawn meanwhile.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/features/santa/data/santa_failure.dart';
import 'package:rounds/features/santa/models/santa_answer.dart';
import 'package:rounds/features/santa/models/santa_detail.dart';
import 'package:rounds/features/santa/state/santa_answer_controller.dart';
import 'package:rounds/features/santa/state/santa_providers.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_santa_repository.dart';
import 'santa_state_kit.dart';

void main() {
  late FakeSantaRepository santa;
  late ProviderContainer container;

  SantaAnswerController answers() =>
      container.read(santaAnswerProvider(swapId).notifier);
  PickedSantaAnswer? picked() => container.read(santaAnswerProvider(swapId));
  SantaDetail shown() => container.read(shownSantaProvider(swapId)).value!;
  Future<SantaAnswer?> saved() async =>
      (await container.read(santaDetailProvider(swapId).future)).myAnswer;

  setUp(() async {
    santa = theSwap(alex);
    container = santaContainer(alex, santa);
    await container.read(santaDetailProvider(swapId).future);
  });

  test('nothing of its own until a pick', () {
    expect(picked(), isNull);
    expect(shown().myAnswer, isNull);
    expect(shown().unansweredIds, contains(alex.id));
  });

  test('a pick shows at once, in who\'s in too, saves, and gives way to '
      'the Secret Santa read again', () async {
    santa.answerHold = Completer();
    final pick = answers().pick(SantaAnswer.joined);
    expect(picked(), const PickedSantaAnswer(SantaAnswer.joined));
    expect(shown().myAnswer, SantaAnswer.joined);
    expect(shown().joinedIds, [alex.id]);
    expect(shown().unansweredIds, isNot(contains(alex.id)));

    santa.answerHold!.complete();
    expect(await pick, isNull);
    expect(santa.answers[alex.id], SantaAnswer.joined);
    expect(await saved(), SantaAnswer.joined);
    await pumpEventQueue();
    expect(picked(), isNull);
    expect(shown().myAnswer, SantaAnswer.joined);
    expect(santa.loads, hasLength(2));
  });

  test('a failed save puts back what the server has and says so', () async {
    santa.answers[alex.id] = SantaAnswer.notThisYear;
    container.invalidate(santaDetailProvider(swapId));
    await container.read(santaDetailProvider(swapId).future);
    santa.answerFailure = const SantaFailure(SantaProblem.unreachable);

    expect(await answers().pick(SantaAnswer.joined), SantaProblem.unreachable);
    expect(picked(), const PickedSantaAnswer(SantaAnswer.notThisYear));
    expect(shown().myAnswer, SantaAnswer.notThisYear);
    expect(santa.answers[alex.id], SantaAnswer.notThisYear);
    // Nothing changed, so it isn't read again.
    expect(santa.loads, hasLength(2));
  });

  test('picks save one after another, so the last one picked is the last '
      'saved', () async {
    santa.answerHold = Completer();
    final first = answers().pick(SantaAnswer.joined);
    final second = answers().pick(SantaAnswer.notThisYear);
    expect(picked(), const PickedSantaAnswer(SantaAnswer.notThisYear));
    santa.answerHold!.complete();
    expect(await first, isNull);
    expect(await second, isNull);
    expect(
      [for (final sent in santa.answered) sent.answer],
      [SantaAnswer.joined, SantaAnswer.notThisYear],
    );
    expect(await saved(), SantaAnswer.notThisYear);
  });

  test('an answer after the draw is refused, puts back the last one, and '
      'reads the Secret Santa again, so the screen shows it drawn', () async {
    santa.drawnAt = DateTime.utc(2026, 12, 10, 20);

    expect(await answers().pick(SantaAnswer.joined), SantaProblem.alreadyDrawn);
    expect(picked(), const PickedSantaAnswer(null));
    await pumpEventQueue();
    final detail = await container.read(santaDetailProvider(swapId).future);
    expect(detail.isDrawn, isTrue);
    await pumpEventQueue();
    expect(picked(), isNull);
  });

  test('signed out, nothing is picked or sent, and the Secret Santa '
      'reads as not found', () async {
    final signedOut = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(FakeAuth.signedOut()),
        santaRepositoryProvider.overrideWithValue(santa),
      ],
    );
    addTearDown(signedOut.dispose);
    signedOut.listen(santaAnswerProvider(swapId), (_, _) {});
    final sent = santa.answered.length;

    expect(
      await signedOut
          .read(santaAnswerProvider(swapId).notifier)
          .pick(SantaAnswer.joined),
      SantaProblem.notFound,
    );
    expect(signedOut.read(santaAnswerProvider(swapId)), isNull);
    expect(santa.answered, hasLength(sent));
    await expectLater(
      signedOut.read(santaDetailProvider(swapId).future),
      throwsA(
        isA<SantaFailure>().having(
          (f) => f.problem,
          'problem',
          SantaProblem.notFound,
        ),
      ),
    );
  });
}
