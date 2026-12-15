// The poll's requests as Supabase sees them (Chat piece 2, Part E),
// against a stand-in REST API: starting, reading, voting and closing go to
// Part A's server functions with their own argument names, every error is
// read by its code alone, and an event chat's poll line reads as a card.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_poll/chat_poll_failure.dart';
import 'package:rounds/features/chat_poll/supabase_chat_poll_repository.dart';

import '../../support/fake_postgrest.dart';

const pollRow = {
  'id': 'p1',
  'event_message_id': 'm1',
  'group_message_id': null,
  'event_id': 'e1',
  'group_id': null,
  'asker_id': 'priya',
  'question': 'Which pie?',
  'many': false,
  'closed_at': null,
};

Matcher failsWith(ChatPollProblem problem) => throwsA(
  isA<ChatPollFailure>().having((f) => f.problem, 'problem', problem),
);

void main() {
  late FakePostgrest server;
  late SupabaseChatPollRepository polls;

  setUp(() async {
    server = await FakePostgrest.start();
    polls = SupabaseChatPollRepository(server.client);
  });
  tearDown(() => server.stop());

  test('start calls start_chat_poll with the event\'s chat, and returns '
      'the poll\'s id', () async {
    server.answer = (_) => (status: 200, body: pollRow);
    final id = await polls.start(
      room: const ChatRoom.event('e1'),
      clientId: 'c1',
      question: 'Which pie?',
      choices: ['Pumpkin', 'Pecan', 'Apple'],
      many: false,
    );

    expect(id, 'p1');
    final request = server.seen.single;
    expect(request.target, 'rpc/start_chat_poll');
    expect(request.body, {
      'client_id': 'c1',
      'question': 'Which pie?',
      'choices': ['Pumpkin', 'Pecan', 'Apple'],
      'many': false,
      'event_id': 'e1',
      'group_id': null,
    });
  });

  test('start in a crew chat names the group, not an event', () async {
    server.answer = (_) => (
      status: 200,
      body: {...pollRow, 'event_id': null, 'group_id': 'g1', 'many': true},
    );
    await polls.start(
      room: const ChatRoom.group('g1'),
      clientId: 'c1',
      question: 'Which pie?',
      choices: ['Pumpkin', 'Pecan'],
      many: true,
    );

    final body = server.seen.single.body! as Map<String, Object?>;
    expect(body['event_id'], isNull);
    expect(body['group_id'], 'g1');
    expect(body['many'], true);
  });

  test('start reads RD069 as bad choices, RD015 as cancelled and 23514 as '
      'refused', () async {
    for (final (code, problem) in [
      ('RD069', ChatPollProblem.badChoices),
      ('RD015', ChatPollProblem.cancelled),
      ('23514', ChatPollProblem.refused),
      ('RD007', ChatPollProblem.notFound),
      ('RD006', ChatPollProblem.notFound),
      ('RD047', ChatPollProblem.unreachable),
    ]) {
      server.answer = (_) => postgrestError(code);
      await expectLater(
        polls.start(
          room: const ChatRoom.event('e1'),
          clientId: 'c1',
          question: 'Which pie?',
          choices: ['Pumpkin', 'Pecan'],
          many: false,
        ),
        failsWith(problem),
      );
    }
  });

  test('poll reads the row, its choices in order and its votes oldest '
      'first, leaving out a vote for a choice it doesn\'t have', () async {
    server.answer = (request) => switch (request.target) {
      'chat_polls' => (
        status: 200,
        body: [
          {...pollRow, 'closed_at': '2026-11-28T18:55:00+00:00'},
        ],
      ),
      'chat_poll_choices' => (
        status: 200,
        body: [
          {'id': 'c1', 'label': 'Pumpkin'},
          {'id': 'c2', 'label': 'Pecan'},
        ],
      ),
      _ => (
        status: 200,
        body: [
          {'choice_id': 'c1', 'user_id': 'priya'},
          {'choice_id': 'c2', 'user_id': 'sam'},
          {'choice_id': 'c1', 'user_id': 'jordan'},
          {'choice_id': 'gone', 'user_id': 'alex'},
        ],
      ),
    };
    final read = await polls.poll('p1');

    expect(read.question, 'Which pie?');
    expect(read.askerId, 'priya');
    expect(read.many, isFalse);
    expect(read.isClosed, isTrue);
    expect([for (final c in read.choices) c.label], ['Pumpkin', 'Pecan']);
    expect(read.idsOf('c1'), ['priya', 'jordan']);
    expect(read.idsOf('c2'), ['sam']);
    expect(read.voterCount, 3);
    expect([for (final c in read.leaders) c.label], ['Pumpkin']);

    final row = server.seen[0];
    expect(row.query['id'], 'eq.p1');
    expect(row.query['limit'], '1');
    final choices = server.seen[1];
    expect(choices.target, 'chat_poll_choices');
    expect(choices.query['poll_id'], 'eq.p1');
    expect(choices.query['order'], 'position.asc.nullslast');
    final votes = server.seen[2];
    expect(votes.target, 'chat_poll_votes');
    expect(votes.query['poll_id'], 'eq.p1');
    expect(votes.query['order'], 'created_at.asc.nullslast,id.asc.nullslast');
  });

  test('a poll the caller can\'t read is notFound', () async {
    server.answer = (_) => (status: 200, body: <Object>[]);
    expect(polls.poll('p1'), failsWith(ChatPollProblem.notFound));
  });

  test('vote calls vote_in_chat_poll with the choice and returns whether '
      'it is picked now', () async {
    server.answer = (_) => (status: 200, body: true);
    expect(await polls.vote('c1'), isTrue);
    server.answer = (_) => (status: 200, body: false);
    expect(await polls.vote('c1'), isFalse);

    expect(
      [for (final r in server.seen) r.target],
      ['rpc/vote_in_chat_poll', 'rpc/vote_in_chat_poll'],
    );
    expect(server.seen.first.body, {'choice_id': 'c1'});
    server.answer = (_) => postgrestError('RD067');
    await expectLater(polls.vote('c1'), failsWith(ChatPollProblem.closed));
  });

  test('close calls close_chat_poll; RD068 is not the asker', () async {
    server.answer = (_) => (status: 200, body: pollRow);
    await polls.close('p1');
    expect(server.seen.single.target, 'rpc/close_chat_poll');
    expect(server.seen.single.body, {'poll_id': 'p1'});

    for (final (code, problem) in [
      ('RD066', ChatPollProblem.notFound),
      ('RD068', ChatPollProblem.notAsker),
      ('RD001', ChatPollProblem.notFound),
    ]) {
      server.answer = (_) => postgrestError(code);
      await expectLater(polls.close('p1'), failsWith(problem));
    }
  });

  group('an event chat\'s poll line', () {
    Map<String, Object?> line(Map<String, Object?> data) => {
      'id': 'm1',
      'event_id': 'e1',
      'user_id': null,
      'kind': 'system',
      'body': '',
      'client_id': null,
      'reply_to_id': null,
      'data': data,
      'created_at': '2026-11-28T18:50:00+00:00',
    };

    test('reads as the poll\'s card, its asker its author', () {
      final message = ChatMessage.fromRow(
        line({'line': 'poll', 'poll_id': 'p1', 'actor_id': 'priya'}),
      );

      expect(message.kind, ChatMessageKind.poll);
      expect(message.card, const ChatPollCard('p1'));
      expect(message.authorId, 'priya');
      expect(message.isSystem, isFalse);
      // Kept on the phone and read back, it is the same card.
      expect(ChatMessage.fromRow(message.toRow()), message);
    });

    test('without its poll\'s id stays a grey line the thread leaves out', () {
      final message = ChatMessage.fromRow(line({'line': 'poll'}));

      expect(message.isSystem, isTrue);
      expect(message.line, isNull);
      expect(message.card, isNull);
    });

    test('a crew chat\'s poll card reads by its kind', () {
      final message = ChatMessage.fromRow({
        ...line({'poll_id': 'p2'}),
        'event_id': null,
        'group_id': 'g1',
        'user_id': 'priya',
        'kind': 'poll',
      });

      expect(message.card, const ChatPollCard('p2'));
      expect(message.room, const ChatRoom.group('g1'));
    });
  });
}
