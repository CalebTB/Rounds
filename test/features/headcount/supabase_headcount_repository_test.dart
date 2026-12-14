// The headcount's requests as Supabase sees them (Chat piece 2, Part D),
// against a stand-in REST API: asking, reading, answering, closing and
// making it an event go to Part A's server functions with their own
// argument names, and every error is read by its code alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/events/event_draft.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/headcount/headcount.dart';
import 'package:rounds/features/headcount/headcount_failure.dart';
import 'package:rounds/features/headcount/supabase_headcount_repository.dart';

import '../../support/fake_postgrest.dart';
import '../../support/fake_time_zone.dart';

const cardRow = {
  'id': 'm1',
  'group_id': 'g1',
  'user_id': 'priya',
  'kind': 'headcount',
  'body': '',
  'client_id': 'c1',
  'data': {'headcount_id': 'h1'},
  'created_at': '2026-11-28T18:43:00+00:00',
};

const headcountRow = {
  'id': 'h1',
  'message_id': 'm1',
  'group_id': 'g1',
  'asker_id': 'priya',
  'question': 'Lake day Saturday?',
  'day': '2026-12-19',
  'closed_at': null,
  'event_id': null,
};

Matcher failsWith(HeadcountProblem problem) => throwsA(
  isA<HeadcountFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late FakePostgrest server;
  late SupabaseHeadcountRepository headcounts;

  setUp(() async {
    server = await FakePostgrest.start();
    headcounts = SupabaseHeadcountRepository(server.client);
  });
  tearDown(() => server.stop());

  test('ask calls ask_headcount with the group, client id, question and '
      'day, and returns the card', () async {
    server.answer = (_) => (status: 200, body: cardRow);
    final card = await headcounts.ask(
      groupId: 'g1',
      clientId: 'c1',
      question: 'Lake day Saturday?',
      day: const CalendarDay(2026, 12, 19),
    );

    expect(card.kind, ChatMessageKind.headcount);
    expect(card.card, const ChatHeadcountCard('h1'));
    expect(card.room, const ChatRoom.group('g1'));
    final request = server.seen.single;
    expect(request.target, 'rpc/ask_headcount');
    expect(request.body, {
      'group_id': 'g1',
      'client_id': 'c1',
      'question': 'Lake day Saturday?',
      'day': '2026-12-19',
    });
  });

  test(
    'headcount reads the row and its answers, oldest change first',
    () async {
      server.answer = (request) => request.target == 'headcounts'
          ? (status: 200, body: [headcountRow])
          : (
              status: 200,
              body: [
                {'user_id': 'priya', 'answer': 'in'},
                {'user_id': 'jordan', 'answer': 'maybe'},
                {'user_id': 'sam', 'answer': 'later'},
              ],
            );
      final read = await headcounts.headcount('h1');

      expect(read.question, 'Lake day Saturday?');
      expect(read.day, const CalendarDay(2026, 12, 19));
      expect(read.isClosed, isFalse);
      expect(read.answers, {
        'priya': HeadcountAnswer.yes,
        'jordan': HeadcountAnswer.maybe,
      });
      final row = server.seen.first;
      expect(row.query['id'], 'eq.h1');
      expect(row.query['limit'], '1');
      final answers = server.seen.last;
      expect(answers.target, 'headcount_answers');
      expect(answers.query['headcount_id'], 'eq.h1');
      expect(
        answers.query['order'],
        'updated_at.asc.nullslast,id.asc.nullslast',
      );
    },
  );

  test('a headcount the caller can\'t read is notFound', () async {
    server.answer = (_) => (status: 200, body: <Object>[]);
    expect(headcounts.headcount('h1'), failsWith(HeadcountProblem.notFound));
  });

  test('answer sends in, maybe, out, and null to take it back', () async {
    server.answer = (_) => (status: 200, body: null);
    await headcounts.answer('h1', HeadcountAnswer.yes);
    await headcounts.answer('h1', HeadcountAnswer.no);
    await headcounts.answer('h1', null);

    expect(
      [for (final r in server.seen) r.target],
      [for (var i = 0; i < 3; i++) 'rpc/answer_headcount'],
    );
    expect(
      [for (final r in server.seen) r.body],
      [
        {'headcount_id': 'h1', 'answer': 'in'},
        {'headcount_id': 'h1', 'answer': 'out'},
        {'headcount_id': 'h1', 'answer': null},
      ],
    );
  });

  test(
    'close calls close_headcount; the server\'s codes become problems',
    () async {
      server.answer = (_) => (status: 200, body: headcountRow);
      await headcounts.close('h1');
      expect(server.seen.single.target, 'rpc/close_headcount');
      expect(server.seen.single.body, {'headcount_id': 'h1'});

      for (final (code, problem) in [
        ('RD066', HeadcountProblem.notFound),
        ('RD067', HeadcountProblem.closed),
        ('RD068', HeadcountProblem.notAsker),
        ('23514', HeadcountProblem.refused),
        ('RD047', HeadcountProblem.unreachable),
      ]) {
        server.answer = (_) => postgrestError(code);
        await expectLater(headcounts.close('h1'), failsWith(problem));
      }
    },
  );

  test('toEvent calls headcount_to_event with the form\'s fields, not '
      'create_event', () async {
    server.answer = (_) => (status: 200, body: 'e1');
    final made = await headcounts.toEvent(
      'h1',
      EventDraft(
        title: 'Lake day',
        day: CalendarDay(2026, 12, 19),
        time: ClockTime(10, 0),
        note: '',
        placeName: '',
        address: '',
      ),
      zone: FakeTimeZone.central,
      zoneName: 'America/Chicago',
      eventId: 'e1',
    );

    expect(made, 'e1');
    final request = server.seen.single;
    expect(request.target, 'rpc/headcount_to_event');
    final body = request.body! as Map<String, Object?>;
    expect(body['headcount_id'], 'h1');
    expect(body['event_title'], 'Lake day');
    expect(body['event_starts_at'], '2026-12-19T16:00:00.000Z');
    expect(body['event_starts_on'], isNull);
    expect(body['new_event_id'], 'e1');
    expect(body['event_time_zone'], 'America/Chicago');
    expect(body['event_circle_id'], isNull);
    expect(body['event_guests_on'], false);
    expect(body.containsKey('event_group_id'), isFalse);
  });

  test('toEvent reads RD065 as already an event, RD067 as closed and '
      'RD070 as nobody In', () async {
    for (final (code, problem) in [
      ('RD065', EventsProblem.alreadyAnEvent),
      ('RD067', EventsProblem.headcountClosed),
      ('RD070', EventsProblem.nobodyIn),
      ('RD066', EventsProblem.notFound),
      ('RD008', EventsProblem.idTaken),
    ]) {
      server.answer = (_) => postgrestError(code);
      await expectLater(
        headcounts.toEvent(
          'h1',
          EventDraft(
            title: 'Lake day',
            day: CalendarDay(2026, 12, 19),
            note: '',
            placeName: '',
            address: '',
          ),
          zone: FakeTimeZone.central,
          eventId: 'e1',
        ),
        throwsA(
          isA<EventsFailure>().having((f) => f.problem, 'problem', problem),
        ),
      );
    }
  });
}
