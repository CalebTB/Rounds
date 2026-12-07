// The date polls repository's requests (Sprint 7), against a stand-in for
// Supabase's REST API: the three server functions and their arguments, and
// how each server error code becomes a problem, read from the code alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/poll/poll_draft.dart';
import 'package:rounds/features/poll/supabase_polls_repository.dart';

import '../../support/fake_postgrest.dart';

const usuals = '5c1d3b9f-7e2a-4f9b-8d0c-3e8f6a0b2c5d';
const poll = '4b0c2a8e-6f1d-4e8a-9c3b-2d7e5f9a1b6c';
const saturday = '7e3f1c2d-8a9b-4c5d-a6e7-f8091a2b3c4d';

Matcher failsWith(EventsProblem problem) =>
    throwsA(isA<EventsFailure>().having((f) => f.problem, 'problem', problem));

void main() {
  late FakePostgrest server;
  late SupabasePollsRepository polls;

  setUp(() async {
    server = await FakePostgrest.start();
    polls = SupabasePollsRepository(server.client);
  });
  tearDown(() => server.stop());

  final draft = PollDraft(
    title: '  Game night ',
    days: const [CalendarDay(2026, 12, 11), CalendarDay(2026, 12, 4)],
    time: const ClockTime(19, 0),
    placeName: 'Sam\'s',
    address: ' ',
  );

  group('createPoll', () {
    test('calls create_poll with the group, the days in order, the time, the '
        'zone and the id the phone picked: all nine keys', () async {
      server.answer = (_) => (status: 200, body: poll);
      final id = await polls.createPoll(
        draft,
        groupId: usuals,
        zoneName: 'America/Chicago',
        eventId: poll,
      );

      expect(id, poll);
      final request = server.seen.single;
      expect(request.method, 'POST');
      expect(request.target, 'rpc/create_poll');
      expect(request.body, {
        'target_group_id': usuals,
        'poll_event_id': poll,
        'poll_title': 'Game night',
        'poll_days': ['2026-12-04', '2026-12-11'],
        'poll_time': '19:00:00',
        'poll_time_zone': 'America/Chicago',
        'poll_place_name': 'Sam\'s',
        'poll_address': null,
        'poll_note': null,
      });
    });

    test('a poll with no time sends none', () async {
      server.answer = (_) => (status: 200, body: poll);
      await polls.createPoll(
        PollDraft(title: 'Brunch', days: draft.days),
        groupId: usuals,
        zoneName: 'UTC',
        eventId: poll,
      );
      expect(
        (server.seen.single.body! as Map<String, Object?>)['poll_time'],
        isNull,
      );
      expect(
        (server.seen.single.body! as Map<String, Object?>).keys,
        unorderedEquals([
          'target_group_id',
          'poll_event_id',
          'poll_title',
          'poll_days',
          'poll_time',
          'poll_time_zone',
          'poll_place_name',
          'poll_address',
          'poll_note',
        ]),
        reason: 'every key, nulls too, or the call is ambiguous with v1',
      );
    });

    for (final (code, problem) in [
      ('RD006', EventsProblem.notAMember),
      ('RD008', EventsProblem.idTaken),
      ('RD020', EventsProblem.dayPassed),
      ('23514', EventsProblem.refused),
      ('RD001', EventsProblem.notFound),
      ('XX000', EventsProblem.unreachable),
    ]) {
      test('$code is ${problem.name}', () async {
        server.answer = (_) => postgrestError(code, message: 'poll_max_days');
        await expectLater(
          polls.createPoll(
            draft,
            groupId: usuals,
            zoneName: 'UTC',
            eventId: poll,
          ),
          failsWith(problem),
        );
      });
    }

    test('no connection is the server not reached', () async {
      await server.goOffline();
      await expectLater(
        polls.createPoll(
          draft,
          groupId: usuals,
          zoneName: 'UTC',
          eventId: poll,
        ),
        failsWith(EventsProblem.unreachable),
      );
    });
  });

  group('vote', () {
    test('calls vote_on_poll with the day and the answer', () async {
      server.answer = (_) => (status: 204, body: null);
      await polls.vote(saturday, available: false);

      final request = server.seen.single;
      expect(request.target, 'rpc/vote_on_poll');
      expect(request.body, {
        'vote_option_id': saturday,
        'vote_available': false,
      });
    });

    for (final (code, problem) in [
      ('RD019', EventsProblem.pollClosed),
      ('RD015', EventsProblem.cancelled),
      ('RD007', EventsProblem.notFound),
      ('XX000', EventsProblem.unreachable),
    ]) {
      test('$code is ${problem.name}', () async {
        server.answer = (_) => postgrestError(code);
        await expectLater(
          polls.vote(saturday, available: true),
          failsWith(problem),
        );
      });
    }
  });

  group('pick', () {
    test('calls pick_poll_day with the poll and the day', () async {
      server.answer = (_) => (status: 204, body: null);
      await polls.pick(poll, saturday);

      final request = server.seen.single;
      expect(request.target, 'rpc/pick_poll_day');
      expect(request.body, {'pick_event_id': poll, 'pick_option_id': saturday});
    });

    for (final (code, problem) in [
      ('RD019', EventsProblem.pollClosed),
      ('RD020', EventsProblem.dayPassed),
      ('RD015', EventsProblem.cancelled),
      ('RD007', EventsProblem.notFound),
      ('XX000', EventsProblem.unreachable),
    ]) {
      test('$code is ${problem.name}', () async {
        server.answer = (_) => postgrestError(code);
        await expectLater(polls.pick(poll, saturday), failsWith(problem));
      });
    }
  });
}
