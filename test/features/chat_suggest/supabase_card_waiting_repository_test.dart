// Chat piece 6, Part B: the card row's requests, against a stand-in for
// Supabase's REST API: nudges-1's event_waiting and nudge_all with answers
// only, and how each server error becomes a problem the row can word,
// RD016's detail included.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';
import 'package:rounds/features/chat_suggest/card_waiting_repository.dart';
import 'package:rounds/features/chat_suggest/supabase_card_waiting_repository.dart';
import 'package:rounds/features/nudge/nudge_failure.dart';

import '../../support/fake_postgrest.dart';

const alex = '00000000-0000-4000-8000-000000000003';
const lunch = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';

Matcher failsWith(NudgeProblem problem) =>
    throwsA(isA<NudgeFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  late FakePostgrest server;
  late SupabaseCardWaitingRepository repository;

  setUp(() async {
    server = await FakePostgrest.start();
    repository = SupabaseCardWaitingRepository(server.client);
  });
  tearDown(() => server.stop());

  test(
    'waiting calls event_waiting with the event and reads answers',
    () async {
      server.answer = (_) => (
        status: 200,
        body: {
          'answer': [
            {
              'user_id': alex,
              'display_name': 'Alex',
              'avatar_path': null,
              'asked_at': '2026-11-23T18:00:00+00:00',
              'nudged_at': null,
            },
          ],
          'pay': <Object>[],
          'bring': <Object>[],
          'people_count': 1,
          'nudge_all_back_at': null,
          'auto': {
            'answers': false,
            'payments': false,
            'bring': false,
            'every_days': 2,
          },
        },
      );
      final waiting = await repository.waiting(lunch);

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/event_waiting');
      expect(request.body, {'event_id': lunch});
      expect(
        waiting,
        const CardWaiting(
          people: [CardWaitingPerson(id: alex, name: 'Alex')],
        ),
      );
    },
  );

  test('nudgeAnswers asks nudge_all for answers only', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'nudged': 3, 'back_at': '2026-11-29T18:20:00+00:00'},
      ],
    );
    final back = await repository.nudgeAnswers(lunch);

    final request = server.seen.single;
    expect(request.target, 'rpc/nudge_all');
    expect(request.body, {
      'event_id': lunch,
      'asks': ['answer'],
    });
    expect(back, DateTime.utc(2026, 11, 29, 18, 20));
  });

  test('nudgeAnswers gives null when nothing new was sent', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'nudged': 3, 'back_at': null},
      ],
    );
    expect(await repository.nudgeAnswers(lunch), isNull);
  });

  test('RD016 says when Nudge all comes back, from its detail', () async {
    server.answer = (_) => (
      status: 400,
      body: {
        'code': 'RD016',
        'message': 'nudge_too_soon',
        'details': '2026-11-29T09:00:00+00:00',
        'hint': null,
      },
    );
    await expectLater(
      repository.nudgeAnswers(lunch),
      throwsA(
        isA<NudgeAllTooSoon>()
            .having((f) => f.problem, 'problem', NudgeProblem.tooSoon)
            .having((f) => f.backAt, 'backAt', DateTime.utc(2026, 11, 29, 9)),
      ),
    );
  });

  final codes = {
    'RD017': NudgeProblem.nothingToNudge,
    'RD015': NudgeProblem.cancelled,
    'RD007': NudgeProblem.notFound,
    'RD001': NudgeProblem.notFound,
    '42501': NudgeProblem.refused,
    '23514': NudgeProblem.unreachable,
  };
  for (final MapEntry(key: code, value: problem) in codes.entries) {
    test('$code is ${problem.name}, reading or nudging', () async {
      server.answer = (_) => postgrestError(code);
      await expectLater(repository.waiting(lunch), failsWith(problem));
      await expectLater(repository.nudgeAnswers(lunch), failsWith(problem));
    });
  }

  test('an answer it cannot read is unreachable', () async {
    server.answer = (_) => (status: 200, body: {'answer': 'nope'});
    await expectLater(
      repository.waiting(lunch),
      failsWith(NudgeProblem.unreachable),
    );
  });
}
