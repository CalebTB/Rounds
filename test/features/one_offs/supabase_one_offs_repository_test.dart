// The one-offs repository on the server functions (Sprint 17): what each
// method sends, how the rows are read, and the error codes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/features/events/rsvp_response.dart';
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
}
