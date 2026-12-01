// The nudge repository's requests, against a stand-in for Supabase's REST
// API: the server function's arguments for each kind, who was nudged in
// the last 24 hours as the clock counts them, and how each server error
// code becomes a problem the screen can word, the same in both methods.
//
// The stand-in answers as PostgREST does (see the events repository's
// test): an error is its HTTP status with `{code, message, details,
// hint}`, where code is the SQLSTATE.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/nudge/nudge_failure.dart';
import 'package:rounds/features/nudge/nudge_kind.dart';
import 'package:rounds/features/nudge/supabase_nudge_repository.dart';

import '../../support/fake_clock.dart';
import '../../support/fake_postgrest.dart';

const alex = '00000000-0000-4000-8000-000000000003';
const riley = '00000000-0000-4000-8000-000000000004';
const friendsgiving = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';

Matcher failsWith(NudgeProblem problem) =>
    throwsA(isA<NudgeFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  late FakePostgrest server;
  late SupabaseNudgeRepository nudges;
  final clock = FakeClock(DateTime.utc(2026, 12, 2, 18));

  setUp(() async {
    server = await FakePostgrest.start();
    nudges = SupabaseNudgeRepository(server.client, clock);
  });
  tearDown(() => server.stop());

  group('send', () {
    for (final kind in NudgeKind.values) {
      test(
        'calls send_nudge with the event, the person and ${kind.wire}',
        () async {
          server.answer = (_) => (status: 204, body: null);
          await nudges.send(friendsgiving, alex, kind);

          final request = server.seen.single;
          expect(request.method, 'POST');
          expect(request.target, 'rpc/send_nudge');
          expect(request.body, {
            'nudge_event_id': friendsgiving,
            'nudge_to': alex,
            'nudge_kind': kind.wire,
          });
        },
      );
    }

    final codes = {
      'RD016': NudgeProblem.tooSoon,
      'RD017': NudgeProblem.nothingToNudge,
      'RD015': NudgeProblem.cancelled,
      'RD007': NudgeProblem.notFound,
      'RD001': NudgeProblem.notFound,
      'RD012': NudgeProblem.off,
      'RD009': NudgeProblem.alreadyDrawn,
      '42501': NudgeProblem.refused,
      '23514': NudgeProblem.unreachable,
      'PGRST301': NudgeProblem.unreachable,
    };
    for (final MapEntry(key: code, value: problem) in codes.entries) {
      test('$code is ${problem.name}, by the code alone', () async {
        // A message that names another problem changes nothing.
        server.answer = (_) => postgrestError(code, message: 'nudge_too_soon');
        await expectLater(
          nudges.send(friendsgiving, alex, NudgeKind.rsvp),
          failsWith(problem),
        );
      });
    }

    test('no connection is unreachable', () async {
      await server.goOffline();
      await expectLater(
        nudges.send(friendsgiving, alex, NudgeKind.rsvp),
        failsWith(NudgeProblem.unreachable),
      );
    });
  });

  group('nudgedRecently', () {
    test('reads who was nudged about the event, of the kind, since 24 '
        'hours before now, naming its one column', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'to_user': alex},
          {'to_user': riley},
          {'to_user': alex},
        ],
      );
      final people = await nudges.nudgedRecently(
        friendsgiving,
        NudgeKind.santa,
      );

      expect(people, {alex, riley});
      final request = server.seen.single;
      expect(request.method, 'GET');
      expect(request.target, 'nudges');
      expect(request.query['select'], 'to_user');
      expect(request.query['event_id'], 'eq.$friendsgiving');
      expect(request.query['kind'], 'eq.santa');
      expect(request.query['sent_at'], 'gt.2026-12-01T18:00:00.000Z');
    });

    test(
      'counts back from the clock, in UTC, whatever zone it is in',
      () async {
        final local = SupabaseNudgeRepository(
          server.client,
          FakeClock(DateTime.utc(2026, 12, 2, 9, 30).toLocal()),
        );
        server.answer = (_) => (status: 200, body: <Object?>[]);
        expect(
          await local.nudgedRecently(friendsgiving, NudgeKind.rsvp),
          isEmpty,
        );
        expect(
          server.seen.single.query['sent_at'],
          'gt.2026-12-01T09:30:00.000Z',
        );
      },
    );

    test('a refused read is refused, and no connection unreachable', () async {
      server.answer = (_) => postgrestError('42501', status: 403);
      await expectLater(
        nudges.nudgedRecently(friendsgiving, NudgeKind.rsvp),
        failsWith(NudgeProblem.refused),
      );
      await server.goOffline();
      await expectLater(
        nudges.nudgedRecently(friendsgiving, NudgeKind.rsvp),
        failsWith(NudgeProblem.unreachable),
      );
    });
  });
}
