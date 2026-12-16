// Chat piece 1's requests as Supabase sees them, against a stand-in REST
// API: a page's reactions read in one request for the whole page, a
// reply's original read by id, a send with a reply and mentions (and a
// plain one exactly as version 1.5 sends it), react, take back and Who
// reacted with their parameters and order, every new error read by
// SQLSTATE alone, and a Realtime reaction read from its payload.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/supabase_chat_changes.dart';
import 'package:rounds/features/chat/supabase_chat_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/fake_postgrest.dart';

const messageRow = {
  'id': 'm1',
  'event_id': 'e1',
  'user_id': 'sam',
  'kind': 'text',
  'body': 'I can. Pick you up at 4:30.',
  'client_id': 'c1',
  'reply_to_id': null,
  'data': <String, dynamic>{},
  'created_at': '2026-11-28T17:58:00+00:00',
};

Matcher failsWith(ChatFailureKind kind) =>
    throwsA(isA<ChatFailure>().having((failure) => failure.kind, 'kind', kind));

void main() {
  late FakePostgrest server;
  late SupabaseChatRepository chat;

  setUp(() async {
    server = await FakePostgrest.start();
    chat = SupabaseChatRepository(server.client);
  });
  tearDown(() => server.stop());

  group('a page\'s reactions', () {
    test('are read in one request for the whole page, oldest first, and '
        'land on their messages', () async {
      final second = {
        ...messageRow,
        'id': 'm2',
        'created_at': '2026-11-28T17:59:00+00:00',
      };
      final third = {
        ...messageRow,
        'id': 'm3',
        'created_at': '2026-11-28T18:00:00+00:00',
      };
      server.answer = (request) => request.target == 'message_reactions'
          ? (
              status: 200,
              body: [
                {'message_id': 'm1', 'user_id': 'riley', 'reaction': 'love'},
                {'message_id': 'm2', 'user_id': 'sam', 'reaction': 'like'},
                {'message_id': 'm1', 'user_id': 'alex', 'reaction': 'fire'},
                {'message_id': 'm1', 'user_id': 'sam', 'reaction': 'haha'},
              ],
            )
          : (status: 200, body: [third, second, messageRow]);
      final page = await chat.messages(ChatRoom.event('e1'));

      expect(server.seen, hasLength(2));
      final reactions = server.seen.last;
      expect(reactions.target, 'message_reactions');
      expect(reactions.query['select'], 'message_id,user_id,reaction');
      expect(reactions.query['message_id'], 'in.("m1","m2","m3")');
      expect(
        reactions.query['order'],
        'created_at.asc.nullslast,user_id.asc.nullslast',
      );
      expect(page[0].reactions.byPerson, {
        'riley': ChatReaction.love,
        'sam': ChatReaction.haha,
      });
      expect(page[1].reactions.of('sam'), ChatReaction.like);
      expect(page[2].reactions, ChatReactions.none);
    });

    test('aren\'t read for an empty page', () async {
      server.answer = (_) => (status: 200, body: <Object>[]);
      expect(await chat.messages(ChatRoom.event('e1')), isEmpty);
      expect(server.seen.single.target, 'event_messages');
    });

    test('a page with a kind this build doesn\'t know still reads, that '
        'one unknown', () async {
      final card = {
        ...messageRow,
        'id': 'm2',
        'kind': 'card',
        'created_at': '2026-11-28T17:59:00+00:00',
      };
      server.answer = (request) => request.target == 'message_reactions'
          ? (status: 200, body: <Object>[])
          : (status: 200, body: [card, messageRow]);
      final page = await chat.messages(ChatRoom.event('e1'));
      expect(
        [for (final message in page) message.kind],
        [ChatMessageKind.text, ChatMessageKind.unknown],
      );
    });
  });

  test('message reads one message by its id, and null when the caller '
      'can\'t see it', () async {
    server.answer = (_) => (status: 200, body: [messageRow]);
    expect((await chat.message(const ChatRoom.event('e1'), 'm1'))?.id, 'm1');
    final request = server.seen.single;
    expect(request.target, 'event_messages');
    expect(request.query['id'], 'eq.m1');
    expect(request.query['limit'], '1');

    server.answer = (_) => (status: 200, body: <Object>[]);
    expect(await chat.message(const ChatRoom.event('e1'), 'm9'), isNull);
  });

  group('send', () {
    test('passes a reply and its mentions, and reads them back', () async {
      server.answer = (_) => (
        status: 200,
        body: {
          ...messageRow,
          'reply_to_id': 'm0',
          'data': {
            'reply_to': 'm0',
            'mentions': ['riley'],
          },
        },
      );
      final sent = await chat.send(
        room: ChatRoom.event('e1'),
        clientId: 'c1',
        body: 'On it',
        replyToId: 'm0',
        mentions: const ['riley'],
      );
      expect(sent.replyToId, 'm0');
      expect(sent.mentions, ['riley']);
      expect(server.seen.single.body, {
        'event_id': 'e1',
        'client_id': 'c1',
        'body': 'On it',
        'reply_to_id': 'm0',
        'mentions': ['riley'],
      });
    });

    test('a plain message makes today\'s call, with neither', () async {
      server.answer = (_) => (status: 200, body: messageRow);
      await chat.send(room: ChatRoom.event('e1'), clientId: 'c1', body: 'Hi');
      expect(server.seen.single.body, {
        'event_id': 'e1',
        'client_id': 'c1',
        'body': 'Hi',
      });
    });
  });

  test('react and take back call their functions', () async {
    server.answer = (request) => request.target == 'rpc/react_to_message'
        ? (
            status: 200,
            body: {
              'message_id': 'm1',
              'event_id': 'e1',
              'user_id': 'sam',
              'reaction': 'wow',
              'created_at': '2026-11-28T18:00:00+00:00',
            },
          )
        : (status: 204, body: null);
    await chat.react(const ChatRoom.event('e1'), 'm1', ChatReaction.wow);
    await chat.takeBack(const ChatRoom.event('e1'), 'm1');
    expect(
      [for (final request in server.seen) request.target],
      ['rpc/react_to_message', 'rpc/take_back_reaction'],
    );
    expect(
      [for (final request in server.seen) request.body],
      [
        {'message_id': 'm1', 'reaction': 'wow'},
        {'message_id': 'm1'},
      ],
    );
  });

  test('whoReacted reads the message\'s reactions oldest first, leaving '
      'out one this build doesn\'t know', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'user_id': 'riley', 'reaction': 'love'},
        {'user_id': 'alex', 'reaction': 'fire'},
        {'user_id': 'sam', 'reaction': 'love'},
        {'user_id': 'jordan', 'reaction': 'question'},
      ],
    );
    expect(await chat.whoReacted(const ChatRoom.event('e1'), 'm1'), [
      (userId: 'riley', reaction: ChatReaction.love),
      (userId: 'sam', reaction: ChatReaction.love),
      (userId: 'jordan', reaction: ChatReaction.question),
    ]);
    final request = server.seen.single;
    expect(request.target, 'message_reactions');
    expect(request.query['select'], 'user_id,reaction');
    expect(request.query['message_id'], 'eq.m1');
    expect(
      request.query['order'],
      'created_at.asc.nullslast,user_id.asc.nullslast',
    );
  });

  test('the new errors are read by SQLSTATE alone', () async {
    for (final (code, kind) in [
      ('RD062', ChatFailureKind.replyGone),
      ('RD063', ChatFailureKind.refused),
      ('RD047', ChatFailureKind.refused),
    ]) {
      server.answer = (_) => postgrestError(code);
      await expectLater(
        chat.send(
          room: ChatRoom.event('e1'),
          clientId: 'c1',
          body: 'Hi',
          replyToId: 'm0',
          mentions: const ['riley'],
        ),
        failsWith(kind),
      );
    }
    for (final (code, kind) in [
      ('RD064', ChatFailureKind.refused),
      ('RD027', ChatFailureKind.notFound),
      ('RD015', ChatFailureKind.cancelled),
      ('RD047', ChatFailureKind.refused),
    ]) {
      server.answer = (_) => postgrestError(code);
      await expectLater(
        chat.react(const ChatRoom.event('e1'), 'm1', ChatReaction.like),
        failsWith(kind),
      );
      await expectLater(
        chat.takeBack(const ChatRoom.event('e1'), 'm1'),
        failsWith(kind),
      );
    }
    server.answer = (_) => postgrestError('42501');
    await expectLater(
      chat.whoReacted(const ChatRoom.event('e1'), 'm1'),
      failsWith(ChatFailureKind.notMember),
    );
  });

  test('no answer at all is offline', () async {
    await server.goOffline();
    await expectLater(
      chat.react(const ChatRoom.event('e1'), 'm1', ChatReaction.like),
      failsWith(ChatFailureKind.offline),
    );
    await expectLater(
      chat.message(const ChatRoom.event('e1'), 'm1'),
      failsWith(ChatFailureKind.offline),
    );
  });

  group('a reaction heard on Realtime', () {
    PostgresChangePayload payload(
      PostgresChangeEvent type, {
      Map<String, dynamic> newRecord = const {},
      Map<String, dynamic> oldRecord = const {},
    }) => PostgresChangePayload(
      schema: 'public',
      table: 'message_reactions',
      commitTimestamp: DateTime.utc(2026, 11, 28, 18),
      eventType: type,
      newRecord: newRecord,
      oldRecord: oldRecord,
      errors: null,
    );

    const row = {
      'message_id': 'm1',
      'event_id': 'e1',
      'user_id': 'riley',
      'reaction': 'love',
      'created_at': '2026-11-28T18:00:00+00:00',
    };

    test('a give or a swap carries its new reaction', () {
      for (final type in [
        PostgresChangeEvent.insert,
        PostgresChangeEvent.update,
      ]) {
        expect(
          SupabaseChatChanges.reactionChangeOf(payload(type, newRecord: row)),
          const ChatReactionChange(
            messageId: 'm1',
            userId: 'riley',
            reaction: ChatReaction.love,
          ),
        );
      }
    });

    test('a take-back carries only its key, read from the old row', () {
      expect(
        SupabaseChatChanges.reactionChangeOf(
          payload(
            PostgresChangeEvent.delete,
            oldRecord: {'message_id': 'm1', 'user_id': 'riley'},
          ),
        ),
        const ChatReactionChange(messageId: 'm1', userId: 'riley'),
      );
    });

    test('one it can\'t read, or of a reaction this build doesn\'t know, '
        'is left out', () {
      expect(
        SupabaseChatChanges.reactionChangeOf(
          payload(
            PostgresChangeEvent.insert,
            newRecord: {...row, 'reaction': 'fire'},
          ),
        ),
        isNull,
      );
      expect(
        SupabaseChatChanges.reactionChangeOf(
          payload(PostgresChangeEvent.delete, oldRecord: {'message_id': 'm1'}),
        ),
        isNull,
      );
    });
  });
}
