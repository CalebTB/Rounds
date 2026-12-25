// The one-offs repository on the server functions (Sprint 17): what each
// method sends, how the rows are read, and the error codes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/one_offs/claim/guest_link.dart';
import 'package:rounds/features/one_offs/event_person.dart';
import 'package:rounds/features/one_offs/one_offs_failure.dart';
import 'package:rounds/features/one_offs/supabase_one_offs_repository.dart';

import '../../support/fake_postgrest.dart';

void main() {
  late FakePostgrest server;
  late SupabaseOneOffsRepository oneOffs;

  setUp(() async {
    server = await FakePostgrest.start();
    oneOffs = SupabaseOneOffsRepository(server.client);
  });
  tearDown(() => server.stop());

  group('a guest link, read before anything is joined', () {
    Future<GuestLink> reading(Map<String, Object?> body) {
      server.answer = (_) => (status: 200, body: body);
      return oneOffs.guestLink(code: 'ABCD2345', token: 'tok-sam');
    }

    test('is a GET of the guest function, the token in its header', () async {
      final link = await reading({
        'status': 'live',
        'event': {'title': 'Maya’s housewarming', 'host_first_name': 'Maya'},
        'guest': {'id': 'guest-sam', 'name': 'Sam', 'answer': 'going'},
      });
      final request = server.seen.single;
      expect(request.method, 'GET');
      expect(request.uri.path, '/functions/v1/guest');
      expect(request.query, {'code': 'ABCD2345'});
      expect(request.header('x-guest-token'), 'tok-sam');
      expect(link.status, GuestLinkStatus.live);
      expect(link.title, 'Maya’s housewarming');
      expect(link.hostName, 'Maya');
      expect(link.unclaimed, isTrue);
    });

    test('a claimed guest, a replaced link and an unknown code', () async {
      final claimed = await reading({
        'status': 'live',
        'event': {'title': 'Picnic', 'host_first_name': 'Maya'},
        'guest': null,
      });
      expect(claimed.unclaimed, isFalse);
      final ended = await reading({'status': 'ended'});
      expect(ended.status, GuestLinkStatus.ended);
      expect(ended.title, isNull);
      expect(
        (await reading({'status': 'unknown'})).status,
        GuestLinkStatus.unknown,
      );
    });

    test('too many bad links from one address', () async {
      server.answer = (_) => (status: 429, body: {'error': 'too_many_tries'});
      await expectLater(
        oneOffs.guestLink(code: 'ABCD2345', token: 'tok-sam'),
        throwsA(
          isA<OneOffsFailure>().having(
            (failure) => failure.problem,
            'problem',
            OneOffsProblem.tooManyCodes,
          ),
        ),
      );
    });
  });

  test('my_one_offs: each row, its day, Over and whether you host', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {
          'event_id': 'e1',
          'title': 'Game night',
          'starts_at': null,
          'starts_on': '2026-11-14',
          'time_zone': 'America/Chicago',
          'ends_at': '2026-11-15T06:00:00+00:00',
          'status': 'cancelled',
          'muted': true,
          'is_host': true,
        },
      ],
    );
    final [one] = await oneOffs.myOneOffs();
    expect(server.seen.single.target, 'rpc/my_one_offs');
    expect(one.eventId, 'e1');
    expect(one.startsOn, const CalendarDay(2026, 11, 14));
    expect(one.cancelled, isTrue);
    expect(one.muted, isTrue);
    expect(one.isHost, isTrue);
  });

  test(
    'event_people: members and guests, a web guest with no account',
    () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {
            'kind': 'member',
            'user_id': 'maya',
            'guest_id': null,
            'display_name': 'Maya',
            'avatar_path': null,
            'answer': 'going',
            'plus_ones': 0,
            'answered_by_link': false,
            'is_host': true,
            'venmo': 'maya-v',
            'cashapp': null,
            'zelle': null,
          },
          {
            'kind': 'guest',
            'user_id': null,
            'guest_id': 'g1',
            'display_name': 'Alex',
            'avatar_path': null,
            'answer': null,
            'plus_ones': 0,
            'answered_by_link': true,
            'is_host': false,
            'venmo': null,
            'cashapp': null,
            'zelle': null,
          },
        ],
      );
      final people = await oneOffs.eventPeople('e1');
      expect(server.seen.single.target, 'rpc/event_people');
      expect(server.seen.single.body, {'event_id': 'e1'});
      expect(people.first.answer, RsvpResponse.going);
      expect(people.first.venmo, 'maya-v');
      expect(people.last.kind, EventPersonKind.guest);
      expect(people.last.userId, isNull);
      expect(people.last.answer, isNull);
      expect(people.last.answeredByLink, isTrue);
    },
  );

  test('the link, a new link, mute and leave send the event', () async {
    server.answer = (_) => (status: 200, body: 'ABCD2345');
    expect(await oneOffs.eventLink('e1'), 'ABCD2345');
    expect(await oneOffs.replaceEventLink('e1'), 'ABCD2345');
    server.answer = (_) => (status: 204, body: null);
    await oneOffs.setMuted('e1', true);
    await oneOffs.leave('e1');
    expect(
      [for (final request in server.seen) request.target],
      [
        'rpc/event_link',
        'rpc/replace_event_link',
        'rpc/set_event_muted',
        'rpc/leave_event',
      ],
    );
    expect(server.seen[2].body, {'event_id': 'e1', 'muted': true});
  });

  test('a host leaving before it is over is notOver', () async {
    server.answer = (_) =>
        (status: 400, body: {'code': 'RD059', 'message': 'event_not_over'});
    await expectLater(
      oneOffs.leave('e1'),
      throwsA(
        isA<OneOffsFailure>().having(
          (failure) => failure.problem,
          'problem',
          OneOffsProblem.notOver,
        ),
      ),
    );
  });

  group('web answers (Sprint 18)', () {
    test('claim_web_answers: no arguments, the claimed events', () async {
      server.answer = (_) => (status: 200, body: ['e1', 'e2']);
      expect(await oneOffs.claimWebAnswers(), ['e1', 'e2']);
      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/claim_web_answers');
    });

    test('claim_web_answers: before Your profile is noProfile', () async {
      server.answer = (_) => postgrestError('RD002', message: 'no_profile');
      await expectLater(
        oneOffs.claimWebAnswers(),
        throwsA(
          isA<OneOffsFailure>().having(
            (f) => f.problem,
            'problem',
            OneOffsProblem.noProfile,
          ),
        ),
      );
    });

    test('the code goes through the guest function, as account_code', () async {
      server.answer = (_) => (status: 200, body: {'status': 'sent'});
      await oneOffs.sendWebAnswersCode('sam@example.com');
      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.uri.path, '/functions/v1/guest');
      expect(request.body, {
        'action': 'account_code',
        'email': 'sam@example.com',
      });
    });

    test('the function\'s refusals, by their error code', () async {
      Future<OneOffsProblem> refusal(int status, String error) async {
        server.answer = (_) => (status: status, body: {'error': error});
        try {
          await oneOffs.sendWebAnswersCode('sam@example.com');
        } on OneOffsFailure catch (failure) {
          return failure.problem;
        }
        fail('$error was not refused');
      }

      expect(await refusal(422, 'invalid_email'), OneOffsProblem.refused);
      expect(await refusal(429, 'too_many_codes'), OneOffsProblem.tooManyCodes);
      expect(
        await refusal(502, 'email_unavailable'),
        OneOffsProblem.unreachable,
      );
      expect(await refusal(401, 'not_signed_in'), OneOffsProblem.notFound);
    });

    test('a function that can\'t be reached is unreachable', () async {
      await server.goOffline();
      await expectLater(
        oneOffs.sendWebAnswersCode('sam@example.com'),
        throwsA(
          isA<OneOffsFailure>().having(
            (f) => f.problem,
            'problem',
            OneOffsProblem.unreachable,
          ),
        ),
      );
    });

    test(
      'claim_web_answers_with_code: the email, the code, the events',
      () async {
        server.answer = (_) => (
          status: 200,
          body: {
            'status': 'claimed',
            'event_ids': ['e1'],
          },
        );
        expect(
          await oneOffs.claimWebAnswersWithCode(
            email: 'sam@example.com',
            code: '123456',
          ),
          ['e1'],
        );
        final request = server.seen.single;
        expect(request.target, 'rpc/claim_web_answers_with_code');
        expect(request.body, {'email': 'sam@example.com', 'code': '123456'});
      },
    );

    test('a right code for an email with nothing is claimed, empty', () async {
      server.answer = (_) =>
          (status: 200, body: {'status': 'claimed', 'event_ids': <String>[]});
      expect(
        await oneOffs.claimWebAnswersWithCode(
          email: 'sam@example.com',
          code: '123456',
        ),
        isEmpty,
      );
    });

    test('a wrong, expired or used code is wrongCode', () async {
      server.answer = (_) => (status: 200, body: {'status': 'wrong_code'});
      await expectLater(
        oneOffs.claimWebAnswersWithCode(
          email: 'sam@example.com',
          code: '000000',
        ),
        throwsA(
          isA<OneOffsFailure>().having(
            (f) => f.problem,
            'problem',
            OneOffsProblem.wrongCode,
          ),
        ),
      );
    });
  });
}
