// The events repository's requests, against a stand-in for Supabase's REST
// API: which tables and server functions it asks, that it names every
// column it reads, the filters that make "upcoming", the server functions'
// arguments for a timed and an all-day event, the answer's upsert, and how
// each server error code becomes a problem the screens can word, the same
// in every method. Signed out is notFound everywhere (`EventsProblem`).
//
// The stand-in answers as PostgREST does, and the real postgrest-dart reads
// it: an error is its HTTP status with `{code, message, details, hint}`,
// where code is the SQLSTATE. Signed out, the grants refuse with 42501 and
// a 401; the access rules refuse a signed-in person with 42501 and a 403; a
// server function's own `raise` (RD…, 23514) is a 400.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/event.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/event_repeat.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/events/supabase_events_repository.dart';

import '../../support/fake_postgrest.dart';
import '../../support/fake_time_zone.dart';

const sam = '00000000-0000-4000-8000-000000000001';
const jordan = '00000000-0000-4000-8000-000000000002';
const alex = '00000000-0000-4000-8000-000000000003';
const usuals = '9d460062-8d47-4ff3-b788-e9a7bcbd8eb5';
const swap = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';
const lunch = '7e3f1c2d-8a9b-4c5d-a6e7-f8091a2b3c4d';

Matcher failsWith(EventsProblem problem) =>
    throwsA(isA<EventsFailure>().having((f) => f.problem, 'problem', problem));

/// What PostgREST answers a caller with no session: the grants give the
/// anon role nothing on the three tables or the two server functions.
Answer signedOut(String what) => postgrestError(
  '42501',
  status: 401,
  message: 'permission denied for $what',
);

/// [swapRow] as a date poll still open: no day, two days offered (out of
/// order, as PostgREST may send them), Jordan Can't on Friday and Can on
/// Saturday.
Map<String, Object?> pollRow({List<Object?>? options}) => {
  ...swapRow(secretSanta: null),
  'starts_at': null,
  'ends_at': null,
  'status': 'polling',
  'repeat_unit': null,
  'repeat_every': null,
  'series_id': null,
  'rsvps': <Object?>[],
  'date_poll_options':
      options ??
      [
        {
          'id': 'sat',
          'starts_at': '2026-12-06T01:00:00+00:00',
          'starts_on': null,
          'date_poll_votes': [
            {
              'user_id': jordan,
              'available': true,
              'updated_at': '2026-11-28T20:00:00+00:00',
            },
          ],
        },
        {
          'id': 'fri',
          'starts_at': '2026-12-05T01:00:00+00:00',
          'starts_on': null,
          'date_poll_votes': [
            {
              'user_id': jordan,
              'available': false,
              'updated_at': '2026-11-28T19:00:00+00:00',
            },
          ],
        },
      ],
};

/// Noon on Nov 28 in Central.
final central = DateTime.utc(2026, 11, 28, 18);

Map<String, Object?> swapRow({
  Object? secretSanta = const {'event_id': swap},
  int? costPerHeadCents,
}) => {
  'cost_per_head_cents': costPerHeadCents,
  'id': swap,
  'group_id': usuals,
  'creator_id': sam,
  'title': 'Holiday swap',
  'note': 'Bring a gift',
  'starts_at': '2026-12-06T02:00:00+00:00',
  'starts_on': null,
  'place_name': 'Priya\'s',
  'address': '12 Elm Street',
  'created_at': '2026-11-28T17:35:20.949258+00:00',
  'status': 'scheduled',
  'cancelled_at': null,
  'ends_at': '2026-12-06T06:00:00+00:00',
  'time_zone': 'America/Chicago',
  'repeat_unit': 'week',
  'repeat_every': 2,
  'series_id': swap,
  'bring_list_on': true,
  'rsvps': [
    {
      'user_id': jordan,
      'response': 'maybe',
      'plus_ones': 0,
      'updated_at': '2026-11-28T19:00:00+00:00',
    },
    {
      'user_id': alex,
      'response': 'going',
      'plus_ones': 2,
      'updated_at': '2026-11-28T18:30:00+00:00',
    },
    {
      'user_id': sam,
      'response': 'going',
      'plus_ones': 0,
      'updated_at': '2026-11-28T18:00:00+00:00',
    },
  ],
  'secret_santa': secretSanta,
};

final lunchRow = {
  'id': lunch,
  'group_id': usuals,
  'creator_id': jordan,
  'title': 'Lunch',
  'note': null,
  'starts_at': null,
  'starts_on': '2026-11-28',
  'place_name': null,
  'address': null,
  'created_at': '2026-11-27T12:00:00+00:00',
  'status': 'cancelled',
  'cancelled_at': '2026-11-28T15:00:00+00:00',
  'ends_at': '2026-11-29T06:00:00+00:00',
  'time_zone': 'America/Chicago',
  'repeat_unit': null,
  'repeat_every': null,
  'series_id': null,
  'bring_list_on': false,
  'rsvps': <Object?>[],
  'secret_santa': null,
};

final timedDraft = EventDraft(
  title: ' Holiday swap ',
  day: const CalendarDay(2026, 12, 5),
  time: const ClockTime(20, 0),
  placeName: 'Priya\'s',
  address: '12 Elm Street',
  note: 'Bring a gift',
  secretSanta: true,
  bringList: true,
  repeat: const EventRepeat(RepeatUnit.month, 1),
);

final allDayDraft = EventDraft(
  title: 'Holiday swap',
  day: const CalendarDay(2026, 12, 5),
);

void main() {
  var ids = 0;
  String nextId() => 'id-${++ids}';

  late FakePostgrest server;
  late SupabaseEventsRepository events;

  setUp(() async {
    server = await FakePostgrest.start();
    events = SupabaseEventsRepository(server.client);
  });
  tearDown(() => server.stop());

  void expectNamedColumns(SeenRequest request) {
    final columns = request.query['select']!;
    expect(
      columns,
      'id,group_id,circle_id,creator_id,title,note,starts_at,starts_on,place_name,'
      'address,created_at,status,cancelled_at,ends_at,time_zone,'
      'repeat_unit,repeat_every,series_id,bring_list_on,guests_on,'
      'cost_per_head_cents,'
      'rsvps(user_id,response,plus_ones,updated_at),'
      'secret_santa(event_id),'
      'date_poll_options(id,starts_at,starts_on,'
      'date_poll_votes(user_id,available,updated_at))',
    );
    expect(columns, isNot(contains('*')));
  }

  group('upcoming', () {
    test('asks for the group\'s events whose day hasn\'t ended (ends_at, '
        'decision 8), and its open date polls, which have no day (Sprint '
        '7), with their answers, Secret Santa and poll', () async {
      server.answer = (_) => (status: 200, body: [swapRow(), lunchRow]);
      await events.upcoming(usuals, central);

      final request = server.seen.single;
      expect(request.method, 'GET');
      expect(request.target, 'events');
      expectNamedColumns(request);
      expect(request.query['group_id'], 'eq.$usuals');
      expect(request.query['ends_at'], isNull);
      expect(
        request.query['or'],
        '(ends_at.gt.2026-11-28T18:00:00.000Z,status.eq.polling)',
      );
    });

    test('reads each event, its answers in the order they were given, '
        'and the Secret Santa switch', () async {
      server.answer = (_) => (status: 200, body: [swapRow(), lunchRow]);
      final [swapEvent, lunchEvent] = await events.upcoming(usuals, central);

      final event = swapEvent.event;
      expect(event.id, swap);
      expect(event.groupId, usuals);
      expect(event.creatorId, sam);
      expect(event.isHostedBy(sam), isTrue);
      expect(event.isHostedBy(jordan), isFalse);
      expect(event.title, 'Holiday swap');
      expect(event.note, 'Bring a gift');
      expect(event.start, StartsAt(DateTime.utc(2026, 12, 6, 2)));
      expect(event.placeName, 'Priya\'s');
      expect(event.address, '12 Elm Street');
      expect(event.secretSanta, isTrue);
      expect(event.bringListOn, isTrue);
      expect(event.createdAt, DateTime.parse('2026-11-28T17:35:20.949258Z'));
      expect(swapEvent.answers.keys, [sam, alex, jordan]);
      expect(swapEvent.answerOf(jordan), RsvpResponse.maybe);
      expect(swapEvent.answerOf('someone-else'), isNull);
      expect(swapEvent.count(RsvpResponse.going), 2);
      expect(swapEvent.idsAnswering(RsvpResponse.going), [sam, alex]);
      expect(event.endsAt, DateTime.utc(2026, 12, 6, 6));
      expect(event.status, EventStatus.scheduled);
      expect(event.isCancelled, isFalse);
      expect(event.cancelledAt, isNull);
      expect(event.repeat, EventRepeat.fortnightly);
      expect(event.timeZone, 'America/Chicago');
      expect(event.seriesId, swap);
      // Only guests brought are kept: plus_ones, ready for "Bringing
      // anyone?".
      expect(swapEvent.guests, {alex: 2});
      expect(swapEvent.guestsOf(alex), 2);
      expect(swapEvent.guestsOf(sam), 0);

      expect(lunchEvent.event.start, const StartsOn(CalendarDay(2026, 11, 28)));
      expect(lunchEvent.event.note, isNull);
      expect(lunchEvent.event.placeName, isNull);
      expect(lunchEvent.event.secretSanta, isFalse);
      expect(lunchEvent.event.bringListOn, isFalse);
      expect(lunchEvent.answers, isEmpty);
      expect(lunchEvent.event.isCancelled, isTrue);
      expect(lunchEvent.event.cancelledAt, DateTime.utc(2026, 11, 28, 15));
      expect(lunchEvent.event.repeat, isNull);
    });

    test('Secret Santa is on for a row embedded as a list too, and off for '
        'an empty one', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          swapRow(
            secretSanta: [
              {'event_id': swap},
            ],
          ),
          {...lunchRow, 'secret_santa': <Object?>[]},
        ],
      );
      final read = await events.upcoming(usuals, central);
      expect(read.map((e) => e.event.secretSanta), [true, false]);
    });

    test('a group the caller can\'t see has none', () async {
      // Row-level security hides every row.
      server.answer = (_) => (status: 200, body: <Object?>[]);
      expect(await events.upcoming(usuals, central), isEmpty);
    });

    test('signed out is notFound, read from the code', () async {
      server.answer = (_) => signedOut('table events');
      await expectLater(
        events.upcoming(usuals, central),
        failsWith(EventsProblem.notFound),
      );
    });

    test('any other error, and no connection, is the server not '
        'reached', () async {
      server.answer = (_) => postgrestError('XX000', status: 500);
      await expectLater(
        events.upcoming(usuals, central),
        failsWith(EventsProblem.unreachable),
      );
      await server.goOffline();
      await expectLater(
        events.upcoming(usuals, central),
        failsWith(EventsProblem.unreachable),
      );
    });
  });

  group('past', () {
    test('asks for the group\'s events whose day has ended (ends_at, '
        'decision 8), the latest ended first, capped', () async {
      server.answer = (_) => (status: 200, body: [lunchRow, swapRow()]);
      final past = await events.past(usuals, central, limit: 50);

      final request = server.seen.single;
      expect(request.method, 'GET');
      expect(request.target, 'events');
      expectNamedColumns(request);
      expect(request.query['group_id'], 'eq.$usuals');
      expect(request.query['ends_at'], 'lte.2026-11-28T18:00:00.000Z');
      expect(request.query['order'], 'ends_at.desc.nullslast,id.asc.nullslast');
      expect(request.query['limit'], '50');
      expect([for (final detail in past) detail.event.id], [lunch, swap]);
    });

    test('a refused read is notFound, and no answer is unreachable', () async {
      server.answer = (_) => (
        status: 401,
        body: {'code': '42501', 'message': 'permission denied'},
      );
      await expectLater(
        events.past(usuals, central, limit: 50),
        throwsA(
          isA<EventsFailure>().having(
            (failure) => failure.problem,
            'problem',
            EventsProblem.notFound,
          ),
        ),
      );
    });
  });

  group('hasAnyEvent', () {
    test('asks for one id from the group, past events included', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          {'id': swap},
        ],
      );
      expect(await events.hasAnyEvent(usuals), isTrue);

      final request = server.seen.single;
      expect(request.target, 'events');
      expect(request.query['select'], 'id');
      expect(request.query['group_id'], 'eq.$usuals');
      expect(request.query['limit'], '1');
      expect(request.query.containsKey('or'), isFalse);
    });

    test('is false with none', () async {
      server.answer = (_) => (status: 200, body: <Object?>[]);
      expect(await events.hasAnyEvent(usuals), isFalse);
    });

    test('signed out is notFound, read from the code', () async {
      server.answer = (_) => signedOut('table events');
      await expectLater(
        events.hasAnyEvent(usuals),
        failsWith(EventsProblem.notFound),
      );
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        events.hasAnyEvent(usuals),
        failsWith(EventsProblem.unreachable),
      );
    });
  });

  group('event', () {
    test('reads one event by id, with every answer', () async {
      server.answer = (_) => (status: 200, body: [swapRow()]);
      final detail = await events.event(swap);

      expect(detail.event.title, 'Holiday swap');
      expect(detail.answers, {
        sam: RsvpResponse.going,
        alex: RsvpResponse.going,
        jordan: RsvpResponse.maybe,
      });
      final request = server.seen.single;
      expect(request.target, 'events');
      expectNamedColumns(request);
      expect(request.query['id'], 'eq.$swap');
      // A list of at most one, not `.maybeSingle()`, so an error keeps its
      // SQLSTATE.
      expect(request.query['limit'], '1');
    });

    test(
      'reads a one-off: no group, and it takes guests (Sprint 17)',
      () async {
        server.answer = (_) => (
          status: 200,
          body: [
            {...swapRow(), 'group_id': null, 'guests_on': true},
          ],
        );
        final event = (await events.event(swap)).event;
        expect(event.groupId, isNull);
        expect(event.guestsOn, isTrue);
      },
    );

    test(
      'reads a date poll: no day yet, its days earliest first, and '
      'everyone\'s votes with when each person last voted (Sprint 7)',
      () async {
        server.answer = (_) => (status: 200, body: [pollRow()]);
        final detail = await events.event(swap);

        final event = detail.event;
        expect(event.status, EventStatus.polling);
        expect(event.isPolling, isTrue);
        expect(event.start, isNull);
        expect(event.endsAt, isNull);
        expect(event.hasNoDay, isTrue);
        expect(event.isPastAt(central), isFalse);
        final poll = detail.poll!;
        expect(poll.options.map((o) => o.id), ['fri', 'sat']);
        expect(
          poll.options.first.start,
          StartsAt(DateTime.utc(2026, 12, 5, 1)),
        );
        expect(poll.voteOf('sat', jordan), isTrue);
        expect(poll.voteOf('fri', jordan), isFalse);
        expect(poll.voteOf('fri', alex), isNull);
        expect(poll.hasAnswered(jordan), isTrue);
        expect(poll.hasAnswered(alex), isFalse);
        expect(poll.votedAt[jordan], DateTime.utc(2026, 11, 28, 20));
      },
    );

    test('a poll with no time reads its days as plain dates', () async {
      server.answer = (_) => (
        status: 200,
        body: [
          pollRow(
            options: [
              {
                'id': 'sat',
                'starts_at': null,
                'starts_on': '2026-12-05',
                'date_poll_votes': <Object?>[],
              },
            ],
          ),
        ],
      );
      final detail = await events.event(swap);
      expect(
        detail.poll!.options.single.start,
        const StartsOn(CalendarDay(2026, 12, 5)),
      );
    });

    test('reads the host\'s cost per person, in cents, or none '
        '(money-1)', () async {
      server.answer = (_) =>
          (status: 200, body: [swapRow(costPerHeadCents: 1500)]);
      expect((await events.event(swap)).event.costPerHeadCents, 1500);
      expect(
        server.seen.single.query['select'],
        contains('cost_per_head_cents'),
      );
      server.answer = (_) => (status: 200, body: [swapRow()]);
      expect((await events.event(swap)).event.costPerHeadCents, isNull);
    });

    test('an event that was never a poll has none', () async {
      server.answer = (_) => (status: 200, body: [swapRow()]);
      expect((await events.event(swap)).poll, isNull);
    });

    test('one the caller can\'t see is notFound', () async {
      // Row-level security hides it from anyone outside its group.
      server.answer = (_) => (status: 200, body: <Object?>[]);
      await expectLater(events.event(swap), failsWith(EventsProblem.notFound));
    });

    test('signed out is notFound, read from the error\'s own code, not '
        'its HTTP status', () async {
      server.answer = (_) => signedOut('table events');
      await expectLater(events.event(swap), failsWith(EventsProblem.notFound));
    });

    for (final (code, status, problem) in [
      ('42501', 403, EventsProblem.notFound),
      ('XX000', 500, EventsProblem.unreachable),
      ('PGRST000', 503, EventsProblem.unreachable),
    ]) {
      test('$code with a $status is ${problem.name}', () async {
        server.answer = (_) => postgrestError(code, status: status);
        await expectLater(events.event(swap), failsWith(problem));
      });
    }

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        events.event(swap),
        failsWith(EventsProblem.unreachable),
      );
    });
  });

  group('create', () {
    test('makes a one-off: no group, and guests on (Sprint 17)', () async {
      server.answer = (_) => (status: 200, body: swap);
      await events.create(
        null,
        allDayDraft,
        zone: FakeTimeZone.central,
        eventId: swap,
        guestsOn: true,
      );
      final body = server.seen.single.body as Map<String, Object?>;
      expect(body, containsPair('event_group_id', null));
      expect(body, containsPair('event_guests_on', true));
    });

    test('calls create_event with the moment for a day and a time, and '
        'returns the id', () async {
      server.answer = (_) => (status: 200, body: swap);
      expect(
        await events.create(
          usuals,
          timedDraft,
          zone: FakeTimeZone.central,
          zoneName: 'America/Chicago',
          eventId: swap,
        ),
        swap,
      );

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/create_event');
      expect(request.body, {
        // The phone picks the id (decision 23).
        'new_event_id': swap,
        'event_group_id': usuals,
        'event_title': 'Holiday swap',
        'event_starts_at': '2026-12-06T02:00:00.000Z',
        'event_starts_on': null,
        'event_place_name': 'Priya\'s',
        'event_address': '12 Elm Street',
        'event_note': 'Bring a gift',
        'secret_santa_on': true,
        'bring_list_on': true,
        'event_time_zone': 'America/Chicago',
        'event_repeat_unit': 'month',
        'event_repeat_every': 1,
        'event_circle_id': null,
        'event_guests_on': false,
        // No estimate on this draft (money-1).
        'event_cost_per_head_cents': null,
      });
    });

    test('sends the cost per person, or null for none (money-1)', () async {
      server.answer = (_) => (status: 200, body: swap);
      await events.create(
        usuals,
        EventDraft(
          title: 'Friendsgiving',
          day: const CalendarDay(2026, 11, 28),
          costPerHeadCents: 1500,
        ),
        zone: FakeTimeZone.central,
        eventId: swap,
      );
      await events.create(
        usuals,
        allDayDraft,
        zone: FakeTimeZone.central,
        eventId: swap,
      );
      expect(
        server.seen.first.body,
        containsPair('event_cost_per_head_cents', 1500),
      );
      expect(
        server.seen.last.body,
        containsPair('event_cost_per_head_cents', null),
      );
    });

    test('sends the circle an event is for (Sprint 16.5)', () async {
      server.answer = (_) => (status: 200, body: swap);
      await events.create(
        usuals,
        allDayDraft,
        zone: FakeTimeZone.central,
        eventId: swap,
        circleId: 'circle-climbers',
      );

      expect(
        server.seen.single.body,
        containsPair('event_circle_id', 'circle-climbers'),
      );
    });

    test('sends a day with no time as the day, the same in every '
        'zone', () async {
      server.answer = (_) => (status: 200, body: swap);
      await events.create(
        usuals,
        allDayDraft,
        zone: FakeTimeZone.central,
        eventId: swap,
      );
      await events.create(
        usuals,
        allDayDraft,
        zone: FakeTimeZone.eastern,
        eventId: swap,
      );

      for (final request in server.seen) {
        expect(request.body, {
          'new_event_id': swap,
          'event_group_id': usuals,
          'event_title': 'Holiday swap',
          'event_starts_at': null,
          'event_starts_on': '2026-12-05',
          'event_place_name': null,
          'event_address': null,
          'event_note': null,
          'secret_santa_on': false,
          'bring_list_on': false,
          // No zone name from the phone: the server uses UTC.
          'event_time_zone': null,
          // Never: both repeat fields, as null.
          'event_repeat_unit': null,
          'event_repeat_every': null,
          // The whole group.
          'event_circle_id': null,
          'event_guests_on': false,
          // No estimate (money-1).
          'event_cost_per_head_cents': null,
        });
      }
    });

    test('the same day and time on a phone in Eastern is an hour '
        'earlier', () async {
      server.answer = (_) => (status: 200, body: swap);
      await events.create(
        usuals,
        timedDraft,
        zone: FakeTimeZone.eastern,
        eventId: nextId(),
      );
      expect(
        (server.seen.single.body! as Map)['event_starts_at'],
        '2026-12-06T01:00:00.000Z',
      );
    });

    for (final (code, problem) in [
      ('RD006', EventsProblem.notAMember),
      ('23514', EventsProblem.refused),
      ('RD008', EventsProblem.idTaken),
      ('RD001', EventsProblem.notFound),
      ('XX000', EventsProblem.unreachable),
    ]) {
      test('$code is ${problem.name}, read from the code alone', () async {
        server.answer = (_) => postgrestError(code, message: 'event_not_found');
        await expectLater(
          events.create(
            usuals,
            timedDraft,
            zone: FakeTimeZone.central,
            eventId: nextId(),
          ),
          failsWith(problem),
        );
      });
    }

    test('signed out is notFound', () async {
      server.answer = (_) => signedOut('function create_event');
      await expectLater(
        events.create(
          usuals,
          timedDraft,
          zone: FakeTimeZone.central,
          eventId: nextId(),
        ),
        failsWith(EventsProblem.notFound),
      );
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        events.create(
          usuals,
          timedDraft,
          zone: FakeTimeZone.central,
          eventId: nextId(),
        ),
        failsWith(EventsProblem.unreachable),
      );
    });
  });

  group('update', () {
    test('calls update_event with the event and every field, the repeat '
        'included even when it is Never', () async {
      server.answer = (_) => (status: 204, body: null);
      await events.update(swap, allDayDraft, zone: FakeTimeZone.central);

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/update_event');
      expect(request.body, {
        'target_event_id': swap,
        'event_title': 'Holiday swap',
        'event_starts_at': null,
        'event_starts_on': '2026-12-05',
        'event_place_name': null,
        'event_address': null,
        'event_note': null,
        'secret_santa_on': false,
        'bring_list_on': false,
        'event_time_zone': null,
        'event_repeat_unit': null,
        'event_repeat_every': null,
        // No estimate: 0 clears any (money-1).
        'event_cost_per_head_cents': 0,
      });
    });

    test('sends the cost per person, and 0 once it was taken away, never '
        'null, which would keep it (money-1)', () async {
      server.answer = (_) => (status: 204, body: null);
      await events.update(
        swap,
        EventDraft(
          title: 'Friendsgiving',
          day: const CalendarDay(2026, 11, 28),
          costPerHeadCents: 1550,
        ),
        zone: FakeTimeZone.central,
      );
      await events.update(
        swap,
        EventDraft(
          title: 'Friendsgiving',
          day: const CalendarDay(2026, 11, 28),
          costPerHeadCents: 0,
        ),
        zone: FakeTimeZone.central,
      );
      expect(
        server.seen.first.body,
        containsPair('event_cost_per_head_cents', 1550),
      );
      expect(
        server.seen.last.body,
        containsPair('event_cost_per_head_cents', 0),
      );
    });

    test('always sends the repeat and the phone\'s zone', () async {
      server.answer = (_) => (status: 204, body: null);
      await events.update(
        swap,
        EventDraft(
          title: 'Holiday swap',
          day: const CalendarDay(2026, 12, 5),
          repeat: const EventRepeat(RepeatUnit.day, 3),
        ),
        zone: FakeTimeZone.central,
        zoneName: 'America/New_York',
      );
      final body = server.seen.single.body! as Map;
      expect(body['event_repeat_unit'], 'day');
      expect(body['event_repeat_every'], 3);
      expect(body['event_time_zone'], 'America/New_York');
    });

    test('sends the moment for a day and a time', () async {
      server.answer = (_) => (status: 204, body: null);
      await events.update(swap, timedDraft, zone: FakeTimeZone.central);
      final body = server.seen.single.body! as Map;
      expect(body['event_starts_at'], '2026-12-06T02:00:00.000Z');
      expect(body['event_starts_on'], isNull);
      expect(body['secret_santa_on'], isTrue);
      expect(body['bring_list_on'], isTrue);
    });

    for (final (code, problem) in [
      ('RD007', EventsProblem.notFound),
      ('23514', EventsProblem.refused),
      ('RD006', EventsProblem.notAMember),
      ('RD015', EventsProblem.cancelled),
      ('RD009', EventsProblem.alreadyDrawn),
      ('RD001', EventsProblem.notFound),
      ('XX000', EventsProblem.unreachable),
    ]) {
      test('$code is ${problem.name}, read from the code alone', () async {
        server.answer = (_) => postgrestError(code, message: 'title_refused');
        await expectLater(
          events.update(swap, timedDraft, zone: FakeTimeZone.central),
          failsWith(problem),
        );
      });
    }

    test('signed out is notFound', () async {
      server.answer = (_) => signedOut('function update_event');
      await expectLater(
        events.update(swap, timedDraft, zone: FakeTimeZone.central),
        failsWith(EventsProblem.notFound),
      );
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        events.update(swap, timedDraft, zone: FakeTimeZone.central),
        failsWith(EventsProblem.unreachable),
      );
    });
  });

  group('cancel', () {
    test('calls cancel_event with the event', () async {
      server.answer = (_) => (status: 204, body: null);
      await events.cancel(swap);

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/cancel_event');
      expect(request.body, {'target_event_id': swap});
    });

    for (final (code, problem) in [
      ('RD007', EventsProblem.notFound),
      ('RD009', EventsProblem.alreadyDrawn),
      ('RD001', EventsProblem.notFound),
      ('XX000', EventsProblem.unreachable),
    ]) {
      test('$code is ${problem.name}, read from the code alone', () async {
        server.answer = (_) => postgrestError(code, message: 'event_cancelled');
        await expectLater(events.cancel(swap), failsWith(problem));
      });
    }

    test('signed out is notFound', () async {
      server.answer = (_) => signedOut('function cancel_event');
      await expectLater(events.cancel(swap), failsWith(EventsProblem.notFound));
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        events.cancel(swap),
        failsWith(EventsProblem.unreachable),
      );
    });
  });

  group('answer', () {
    test('upserts the caller\'s own row on event and person', () async {
      await events.answer(swap, personId: sam, response: RsvpResponse.going);

      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rsvps');
      expect(request.query['on_conflict'], 'event_id,user_id');
      expect(request.header('prefer'), contains('resolution=merge-duplicates'));
      expect(request.body, {
        'event_id': swap,
        'user_id': sam,
        'response': 'going',
      });
    });

    test('with guests, sends them in the same write as plus_ones; without, '
        'leaves them out so the row keeps its own', () async {
      await events.answer(
        swap,
        personId: sam,
        response: RsvpResponse.going,
        guests: 2,
      );
      expect(server.seen.single.body, {
        'event_id': swap,
        'user_id': sam,
        'response': 'going',
        'plus_ones': 2,
      });
    });

    test('guests past the limit are refused (23514)', () async {
      server.answer = (_) => postgrestError('23514', message: 'x');
      await expectLater(
        events.answer(
          swap,
          personId: sam,
          response: RsvpResponse.going,
          guests: 6,
        ),
        failsWith(EventsProblem.refused),
      );
    });

    test('sends each answer by its stored name', () async {
      for (final response in RsvpResponse.values) {
        await events.answer(swap, personId: sam, response: response);
      }
      expect(server.seen.map((request) => (request.body! as Map)['response']), [
        'going',
        'maybe',
        'no',
      ]);
    });

    test('a cancelled event is cancelled (RD015)', () async {
      server.answer = (_) => postgrestError('RD015', message: 'x');
      await expectLater(
        events.answer(swap, personId: sam, response: RsvpResponse.going),
        failsWith(EventsProblem.cancelled),
      );
    });

    test('an event the caller can\'t see is notFound', () async {
      // The access rules refuse the write.
      server.answer = (_) => postgrestError(
        '42501',
        status: 403,
        message: 'new row violates row-level security policy for table "rsvps"',
      );
      await expectLater(
        events.answer(swap, personId: sam, response: RsvpResponse.no),
        failsWith(EventsProblem.notFound),
      );
    });

    test('signed out is notFound', () async {
      server.answer = (_) => signedOut('table rsvps');
      await expectLater(
        events.answer(swap, personId: sam, response: RsvpResponse.no),
        failsWith(EventsProblem.notFound),
      );
    });

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        events.answer(swap, personId: sam, response: RsvpResponse.maybe),
        failsWith(EventsProblem.unreachable),
      );
    });
  });
}
