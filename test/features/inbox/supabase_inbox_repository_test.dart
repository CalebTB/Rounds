// The bell's list's requests, against a stand-in for Supabase's REST API:
// how it reads the caller's rows newest first and at most 50, each row's
// snapshots (title, start, zone, the actor's name, what changed, how far
// ahead a reminder came), rows of a later sprint's kind or unreadable ones
// left out; the seen time moved and read through the two server
// functions; the new count; which events still wait on the caller's
// answer; and each server error read by its SQLSTATE alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/pushes/push_kind.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/inbox/inbox_failure.dart';
import 'package:rounds/features/inbox/inbox_item.dart';
import 'package:rounds/features/inbox/inbox_repository.dart';
import 'package:rounds/features/inbox/supabase_inbox_repository.dart';

import '../../support/fake_postgrest.dart';

const alex = '00000000-0000-4000-8000-000000000003';
const jordan = '00000000-0000-4000-8000-000000000002';
const party = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';
const swap = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';

Matcher failsWith(InboxProblem problem) =>
    throwsA(isA<InboxFailure>().having((f) => f.problem, 'problem', problem));

Map<String, Object?> row({
  String id = 'n1',
  String kind = 'event_new',
  String? eventId = party,
  String? actorId = jordan,
  Map<String, Object?>? data,
  String createdAt = '2026-11-28T21:00:00+00:00',
}) => {
  'id': id,
  'kind': kind,
  'event_id': eventId,
  'actor_id': actorId,
  'data':
      data ??
      {
        'title': 'Holiday party',
        'starts_at': '2026-12-13T02:00:00Z',
        'time_zone': 'America/Chicago',
        'actor_name': 'Jordan',
      },
  'created_at': createdAt,
};

void main() {
  late FakePostgrest server;
  late SupabaseInboxRepository inbox;

  setUp(() async {
    server = await FakePostgrest.start();
    inbox = SupabaseInboxRepository(server.client);
  });
  tearDown(() => server.stop());

  SeenRequest seenAt(String target) =>
      server.seen.singleWhere((request) => request.target == target);

  group('recent', () {
    test(
      'reads its columns from notifications, newest first, at most 50',
      () async {
        server.answer = (_) => (status: 200, body: <Object?>[]);
        await inbox.recent();

        final request = seenAt('notifications');
        expect(request.method, 'GET');
        expect(
          request.query['select'],
          'id,kind,event_id,actor_id,data,created_at,group_id,groups(name)',
        );
        expect(
          request.query['order'],
          'created_at.desc.nullslast,id.asc.nullslast',
        );
        expect(request.query['limit'], '${InboxRepository.listLimit}');
        expect(InboxRepository.listLimit, 50);
      },
    );

    test('names each row\'s group (Sprint 16)', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {
            ...row(),
            'group_id': 'g-usuals',
            'groups': {'name': 'The Usuals'},
          },
          {...row(id: 'n2'), 'group_id': null, 'groups': null},
        ],
      );
      final items = await inbox.recent();
      expect(items.first.groupId, 'g-usuals');
      expect(items.first.groupName, 'The Usuals');
      expect(items.first.target.groupId, 'g-usuals');
      expect(items.last.groupId, isNull);
      expect(items.last.groupName, isNull);
    });

    test('reads each row\'s snapshots', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          row(),
          row(
            id: 'n2',
            kind: 'event_changed',
            data: {
              'title': 'Friendsgiving',
              'starts_on': '2026-11-21',
              'time_zone': 'America/New_York',
              'actor_name': 'Jordan',
              'changed': ['time', 'place'],
            },
          ),
          row(
            id: 'n3',
            kind: 'reminder',
            actorId: null,
            data: {
              'title': 'Holiday party',
              'starts_at': '2026-12-13T02:00:00Z',
              'time_zone': 'America/Chicago',
              'lead': 'hours',
            },
          ),
        ],
      );
      final items = await inbox.recent();

      expect(items, [
        InboxItem(
          id: 'n1',
          kind: PushKind.eventNew,
          eventId: party,
          actorId: jordan,
          actorName: 'Jordan',
          title: 'Holiday party',
          start: StartsAt(DateTime.utc(2026, 12, 13, 2)),
          timeZone: 'America/Chicago',
          createdAt: DateTime.utc(2026, 11, 28, 21),
        ),
        InboxItem(
          id: 'n2',
          kind: PushKind.eventChanged,
          eventId: party,
          actorId: jordan,
          actorName: 'Jordan',
          title: 'Friendsgiving',
          start: const StartsOn(CalendarDay(2026, 11, 21)),
          timeZone: 'America/New_York',
          changed: const {InboxChange.time, InboxChange.place},
          createdAt: DateTime.utc(2026, 11, 28, 21),
        ),
        InboxItem(
          id: 'n3',
          kind: PushKind.reminder,
          eventId: party,
          title: 'Holiday party',
          start: StartsAt(DateTime.utc(2026, 12, 13, 2)),
          timeZone: 'America/Chicago',
          lead: ReminderLead.hours,
          createdAt: DateTime.utc(2026, 11, 28, 21),
        ),
      ]);
    });

    test('leaves out a later sprint\'s kind, a row with no event or no '
        'start, and one that can\'t be read, never failing', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          row(id: 'money', kind: 'expense_added'),
          row(id: 'no-event', eventId: null),
          row(id: 'no-start', data: {'title': 'Holiday party'}),
          row(
            id: 'bad-start',
            data: {'title': 'Holiday party', 'starts_on': 'soon'},
          ),
          row(id: 'bad-time', createdAt: 'yesterday'),
          row(id: 'kept'),
        ],
      );
      final items = await inbox.recent();

      expect(items.map((item) => item.id), ['kept']);
    });

    test('a name or title it can\'t read is left out, not the row', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          row(
            data: {
              'title': 'Holiday party',
              'starts_at': '2026-12-13T02:00:00Z',
              'actor_name': '  ',
              'lead': 'month',
            },
          ),
        ],
      );
      final item = (await inbox.recent()).single;

      expect(item.actorName, isNull);
      expect(item.lead, isNull);
      expect(item.timeZone, isNull);
    });
  });

  group('the seen time', () {
    test(
      'markSeen calls mark_inbox_seen and returns the time before',
      () async {
        server.answer = (_) => (status: 200, body: '2026-11-27T15:00:00+00:00');
        final before = await inbox.markSeen();

        final request = seenAt('rpc/mark_inbox_seen');
        expect(request.method, 'POST');
        expect(before, DateTime.utc(2026, 11, 27, 15));
      },
    );

    test('markSeen returns null for a list never opened', () async {
      server.answer = (_) => (status: 200, body: null);
      expect(await inbox.markSeen(), isNull);
    });

    test('newCount reads the seen time, then counts the rows after it, of '
        'the kinds the list shows', () async {
      server.answer = (request) => switch (request.target) {
        'rpc/inbox_seen_at' => (status: 200, body: '2026-11-27T15:00:00Z'),
        _ => (
          status: 200,
          body: [
            {'id': 'a', 'kind': 'event_new'},
            {'id': 'b', 'kind': 'reminder'},
            {'id': 'c', 'kind': 'expense_added'},
          ],
        ),
      };
      expect(await inbox.newCount(), 2);

      final request = seenAt('notifications');
      expect(request.query['select'], 'id,kind');
      expect(request.query['created_at'], 'gt.2026-11-27T15:00:00.000Z');
      expect(
        request.query['order'],
        'created_at.desc.nullslast,id.asc.nullslast',
      );
      expect(request.query['limit'], '${InboxRepository.listLimit}');
    });

    test('newCount counts every row for a list never opened', () async {
      server.answer = (request) => switch (request.target) {
        'rpc/inbox_seen_at' => (status: 200, body: null),
        _ => (
          status: 200,
          body: [
            {'id': 'a', 'kind': 'event_new'},
          ],
        ),
      };
      expect(await inbox.newCount(), 1);
      expect(seenAt('notifications').query.containsKey('created_at'), isFalse);
    });
  });

  group('unanswered', () {
    test('asks nothing when no row asks anything', () async {
      final waiting = await inbox.unanswered(
        personId: alex,
        rsvpEvents: {},
        santaEvents: {},
        now: DateTime.utc(2026, 11, 28, 23),
      );
      expect(server.seen, isEmpty);
      expect(waiting.rsvp, isEmpty);
      expect(waiting.santa, isEmpty);
    });

    test('reads the events still on with the caller\'s own answers, and '
        'keeps those with none', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'id': party, 'rsvps': <Object?>[], 'secret_santa': null},
          {
            'id': swap,
            'rsvps': [
              {'user_id': alex},
            ],
            'secret_santa': {'drawn_at': null, 'ss_participants': <Object?>[]},
          },
        ],
      );
      final waiting = await inbox.unanswered(
        personId: alex,
        rsvpEvents: {party, swap},
        santaEvents: {swap},
        now: DateTime.utc(2026, 11, 28, 23),
      );

      final request = seenAt('events');
      expect(
        request.query['select'],
        'id,rsvps(user_id),secret_santa(drawn_at,ss_participants(user_id))',
      );
      expect(request.query['id'], 'in.("$swap","$party")');
      expect(request.query['status'], 'eq.scheduled');
      expect(request.query['ends_at'], 'gt.2026-11-28T23:00:00.000Z');
      expect(request.query['rsvps.user_id'], 'eq.$alex');
      expect(request.query['secret_santa.ss_participants.user_id'], 'eq.$alex');
      expect(waiting.rsvp, {party});
      expect(waiting.santa, {swap});
    });

    test('a Secret Santa answered, drawn or gone waits on nothing', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {
            'id': 'answered',
            'rsvps': <Object?>[],
            'secret_santa': {
              'drawn_at': null,
              'ss_participants': [
                {'user_id': alex},
              ],
            },
          },
          {
            'id': 'drawn',
            'rsvps': <Object?>[],
            'secret_santa': {
              'drawn_at': '2026-11-27T15:00:00Z',
              'ss_participants': <Object?>[],
            },
          },
          {'id': 'off', 'rsvps': <Object?>[], 'secret_santa': null},
        ],
      );
      final waiting = await inbox.unanswered(
        personId: alex,
        rsvpEvents: {},
        santaEvents: {'answered', 'drawn', 'off'},
        now: DateTime.utc(2026, 11, 28, 23),
      );
      expect(waiting.santa, isEmpty);
    });

    test('a date poll still open waits on the caller\'s vote until they have '
        'voted on a day: its days with the caller\'s own votes only '
        '(Sprint 7)', () async {
      const poll = 'b7e1d9a4-3c2f-4d5e-8a6b-1f0e9d8c7b6a';
      server.answer = (_) => (
        status: 200,
        body: [
          {
            'id': poll,
            'date_poll_options': [
              {'date_poll_votes': <Object?>[]},
              {'date_poll_votes': <Object?>[]},
            ],
          },
          {
            'id': 'voted',
            'date_poll_options': [
              {'date_poll_votes': <Object?>[]},
              {
                'date_poll_votes': [
                  {'user_id': alex},
                ],
              },
            ],
          },
        ],
      );
      final waiting = await inbox.unanswered(
        personId: alex,
        rsvpEvents: {},
        santaEvents: {},
        pollEvents: {poll, 'voted'},
        now: DateTime.utc(2026, 11, 28, 23),
      );

      final request = seenAt('events');
      expect(
        request.query['select'],
        'id,date_poll_options(date_poll_votes(user_id))',
      );
      expect(request.query['id'], 'in.("$poll","voted")');
      expect(request.query['status'], 'eq.polling');
      expect(
        request.query['date_poll_options.date_poll_votes.user_id'],
        'eq.$alex',
      );
      expect(waiting.poll, {poll});
      expect(waiting.rsvp, isEmpty);
      expect(waiting.santa, isEmpty);
    });

    test('no poll asked, nothing is read for polls', () async {
      server.answer = (_) => (status: 200, body: <Object?>[]);
      final waiting = await inbox.unanswered(
        personId: alex,
        rsvpEvents: {party},
        santaEvents: {},
        now: DateTime.utc(2026, 11, 28, 23),
      );
      expect(
        server.seen.where(
          (request) =>
              request.query['select']?.contains('date_poll_options') ?? false,
        ),
        isEmpty,
      );
      expect(waiting.poll, isEmpty);
    });
  });

  group('errors, by SQLSTATE alone', () {
    for (final (code, problem) in [
      ('RD001', InboxProblem.signedOut),
      ('42501', InboxProblem.signedOut),
      ('RD002', InboxProblem.noProfile),
      ('PGRST301', InboxProblem.unreachable),
    ]) {
      test('$code is ${problem.name}, whatever the message', () async {
        server.answer = (_) =>
            postgrestError(code, message: 'event_cancelled no_profile');
        await expectLater(inbox.markSeen(), failsWith(problem));
        await expectLater(inbox.recent(), failsWith(problem));
        await expectLater(inbox.newCount(), failsWith(problem));
        await expectLater(
          inbox.unanswered(
            personId: alex,
            rsvpEvents: {party},
            santaEvents: {},
            now: DateTime.utc(2026, 11, 28, 23),
          ),
          failsWith(problem),
        );
      });
    }

    test('no connection is unreachable', () async {
      await server.goOffline();
      await expectLater(inbox.recent(), failsWith(InboxProblem.unreachable));
      await expectLater(inbox.markSeen(), failsWith(InboxProblem.unreachable));
    });
  });
}
