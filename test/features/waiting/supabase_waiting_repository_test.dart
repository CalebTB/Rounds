// Who hasn't's repository against a stand-in for Supabase's REST API
// (nudges-1, Part B): how `event_waiting`'s answer is read, the calls
// `nudge_all` makes with and without its lists, and how each server error
// becomes a waiting failure, by its code alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/waiting/event_waiting.dart';
import 'package:rounds/features/waiting/supabase_waiting_repository.dart';
import 'package:rounds/features/waiting/waiting_ask.dart';
import 'package:rounds/features/waiting/waiting_failure.dart';
import 'package:rounds/features/waiting/waiting_person.dart';

import '../../support/fake_postgrest.dart';

const friendsgiving = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';
const sam = '00000000-0000-4000-8000-000000000001';
const alex = '00000000-0000-4000-8000-000000000003';

Matcher failsWith(WaitingProblem problem) =>
    throwsA(isA<WaitingFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  late FakePostgrest server;
  late SupabaseWaitingRepository waiting;

  setUp(() async {
    server = await FakePostgrest.start();
    waiting = SupabaseWaitingRepository(server.client);
  });
  tearDown(() => server.stop());

  group('read', () {
    test('calls event_waiting and reads its three lists, the count and '
        'when Nudge all comes back', () async {
      server.answer = (_) => (
        status: 200,
        body: {
          'answer': [
            {
              'user_id': alex,
              'display_name': 'Alex',
              'asked_at': '2026-11-23T18:00:00+00:00',
              'nudged_at': null,
            },
          ],
          'pay': [
            {
              'user_id': sam,
              'display_name': 'Sam',
              'nudged_at': '2026-11-28T17:00:00Z',
              'amount_cents': 1600,
            },
          ],
          'bring': [
            {'user_id': sam, 'display_name': 'Sam', 'nudged_at': null},
          ],
          'people_count': 2,
          'nudge_all_back_at': '2026-11-29T17:00:00+00:00',
        },
      );

      final read = await waiting.read(friendsgiving);

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/event_waiting');
      expect(request.body, {'event_id': friendsgiving});
      expect(
        read,
        EventWaiting(
          answer: [
            WaitingPerson(
              id: alex,
              name: 'Alex',
              askedAt: DateTime.utc(2026, 11, 23, 18),
            ),
          ],
          pay: [
            WaitingPerson(
              id: sam,
              name: 'Sam',
              nudgedAt: DateTime.utc(2026, 11, 28, 17),
              amountCents: 1600,
            ),
          ],
          bring: const [WaitingPerson(id: sam, name: 'Sam')],
          peopleCount: 2,
          nudgeAllBackAt: DateTime.utc(2026, 11, 29, 17),
        ),
      );
    });

    test('an answer with nobody waiting is three empty lists', () async {
      server.answer = (_) => (
        status: 200,
        body: {
          'answer': <Object>[],
          'pay': <Object>[],
          'bring': <Object>[],
          'people_count': 0,
          'nudge_all_back_at': null,
        },
      );
      expect(await waiting.read(friendsgiving), const EventWaiting());
    });

    test('RD007 is not found, 42501 refused, and no connection '
        'unreachable', () async {
      server.answer = (_) => postgrestError('RD007', message: 'not_host');
      await expectLater(
        waiting.read(friendsgiving),
        failsWith(WaitingProblem.notFound),
      );
      server.answer = (_) => postgrestError('42501', status: 403);
      await expectLater(
        waiting.read(friendsgiving),
        failsWith(WaitingProblem.refused),
      );
      await server.goOffline();
      await expectLater(
        waiting.read(friendsgiving),
        failsWith(WaitingProblem.unreachable),
      );
    });
  });

  group('nudge all', () {
    test('calls nudge_all with no lists, and reads how many and when it '
        'comes back', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'nudged': 4, 'back_at': '2026-11-29T17:00:00+00:00'},
        ],
      );

      final sent = await waiting.nudgeAll(friendsgiving);

      final request = server.seen.single;
      expect(request.target, 'rpc/nudge_all');
      expect(request.body, {'event_id': friendsgiving});
      expect(sent.nudged, 4);
      expect(sent.backAt, DateTime.utc(2026, 11, 29, 17));
    });

    test('names the lists asked for, and reads no back_at as none', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'nudged': 1, 'back_at': null},
        ],
      );

      final sent = await waiting.nudgeAll(
        friendsgiving,
        asks: {WaitingAsk.answer, WaitingAsk.bring},
      );

      expect(server.seen.single.body, {
        'event_id': friendsgiving,
        'asks': ['answer', 'bring'],
      });
      expect(sent, (nudged: 1, backAt: null));
    });

    test('RD016 is too soon, with when it comes back from its detail; '
        'RD017 nothing to nudge', () async {
      server.answer = (_) => (
        status: 400,
        body: {
          'code': 'RD016',
          'message': 'nudged_today',
          'details': '2026-11-29T17:00:00Z',
          'hint': null,
        },
      );
      await expectLater(
        waiting.nudgeAll(friendsgiving),
        throwsA(
          isA<WaitingFailure>()
              .having((f) => f.problem, 'problem', WaitingProblem.tooSoon)
              .having(
                (f) => f.backAt,
                'backAt',
                DateTime.utc(2026, 11, 29, 17),
              ),
        ),
      );
      server.answer = (_) => postgrestError('RD017');
      await expectLater(
        waiting.nudgeAll(friendsgiving),
        failsWith(WaitingProblem.nothingToNudge),
      );
    });

    test(
      'an answer of the wrong shape, or with no row, is unreachable',
      () async {
        for (final body in [
          <Object>[],
          {'nudged': 4},
        ]) {
          server.answer = (_) => (status: 200, body: body);
          await expectLater(
            waiting.nudgeAll(friendsgiving),
            failsWith(WaitingProblem.unreachable),
            reason: '$body',
          );
        }
      },
    );
  });
}
