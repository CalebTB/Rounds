// The crew chat's requests as Supabase sees them (Chat piece 2, Part C),
// against a stand-in REST API: a group's room reads group_messages and
// group_message_reactions by its group, and calls the crew chat's own
// server functions with the group in place of the event. Every error is
// still read by SQLSTATE alone.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/supabase_chat_repository.dart';

import '../../support/fake_postgrest.dart';

const crewRow = {
  'id': 'm1',
  'group_id': 'g1',
  'user_id': 'jordan',
  'kind': 'text',
  'body': 'Saturday works for me.',
  'client_id': 'c1',
  'data': <String, dynamic>{},
  'created_at': '2026-11-28T18:41:00+00:00',
};

Matcher failsWith(ChatFailureKind kind) =>
    throwsA(isA<ChatFailure>().having((failure) => failure.kind, 'kind', kind));

void main() {
  late FakePostgrest server;
  late SupabaseChatRepository chat;
  const room = ChatRoom.group('g1');

  setUp(() async {
    server = await FakePostgrest.start();
    chat = SupabaseChatRepository(server.client);
  });
  tearDown(() => server.stop());

  test('messages reads the newest page of the group\'s crew chat, with '
      'its reactions, and each message is the group\'s', () async {
    server.answer = (request) => request.target == 'group_message_reactions'
        ? (
            status: 200,
            body: [
              {'message_id': 'm1', 'user_id': 'sam', 'reaction': 'love'},
            ],
          )
        : (status: 200, body: [crewRow]);
    final messages = await chat.messages(room);

    expect(messages.single.room, room);
    expect(messages.single.reactions.of('sam'), ChatReaction.love);
    final read = server.seen.first;
    expect(read.target, 'group_messages');
    expect(
      read.query['select'],
      'id,group_id,user_id,kind,body,client_id,reply_to_id,data,created_at',
    );
    expect(read.query['group_id'], 'eq.g1');
    expect(read.query.containsKey('event_id'), isFalse);
    expect(server.seen.last.target, 'group_message_reactions');
    expect(server.seen.last.query['message_id'], 'in.("m1")');
  });

  test('one message, by its id, is read from group_messages', () async {
    server.answer = (_) => (status: 200, body: [crewRow]);
    final message = await chat.message(room, 'm1');
    expect(message?.body, 'Saturday works for me.');
    expect(server.seen.single.target, 'group_messages');
    expect(server.seen.single.query['id'], 'eq.m1');
  });

  test('send passes the group, the client id, the words, the reply and the '
      'mentions to send_group_message', () async {
    server.answer = (_) => (status: 200, body: crewRow);
    final sent = await chat.send(
      room: room,
      clientId: 'c1',
      body: 'Saturday works for me.',
      replyToId: 'm0',
      mentions: const ['sam'],
    );
    expect(sent.room, room);
    final request = server.seen.single;
    expect(request.target, 'rpc/send_group_message');
    expect(request.body, {
      'group_id': 'g1',
      'client_id': 'c1',
      'body': 'Saturday works for me.',
      'reply_to_id': 'm0',
      'mentions': ['sam'],
    });
  });

  test('react, take back, who reacted, delete, report, mute and read call '
      'the crew chat\'s functions and table', () async {
    server.answer = (request) => switch (request.target) {
      'rpc/react_to_group_message' => (status: 200, body: <String, Object>{}),
      'rpc/report_group_message' => (status: 200, body: 'r1'),
      'rpc/set_group_chat_muted' => (status: 200, body: true),
      'rpc/mark_group_chat_read' => (status: 200, body: null),
      'group_message_reactions' => (
        status: 200,
        body: [
          {'user_id': 'sam', 'reaction': 'like'},
        ],
      ),
      _ => (status: 204, body: null),
    };
    await chat.react(room, 'm1', ChatReaction.like);
    await chat.takeBack(room, 'm1');
    final who = await chat.whoReacted(room, 'm1');
    await chat.delete(room, 'm1');
    await chat.report(room, 'm2');
    expect(await chat.setMuted(room, muted: true), isTrue);
    expect(await chat.markRead(room), isNull);

    expect(who, [(userId: 'sam', reaction: ChatReaction.like)]);
    expect(
      [for (final request in server.seen) request.target],
      [
        'rpc/react_to_group_message',
        'rpc/take_back_group_reaction',
        'group_message_reactions',
        'rpc/delete_group_message',
        'rpc/report_group_message',
        'rpc/set_group_chat_muted',
        'rpc/mark_group_chat_read',
      ],
    );
    expect(server.seen[2].query['message_id'], 'eq.m1');
    expect(
      [
        for (final request in server.seen)
          if (request.target.startsWith('rpc/')) request.body,
      ],
      [
        {'message_id': 'm1', 'reaction': 'like'},
        {'message_id': 'm1'},
        {'message_id': 'm1'},
        {'message_id': 'm2'},
        {'group_id': 'g1', 'muted': true},
        {'group_id': 'g1'},
      ],
    );
  });

  test('summary reads group_chat_summary\'s one row as the group\'s', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {
          'last_message_id': 'm1',
          'last_message_kind': 'text',
          'last_message_user_id': 'jordan',
          'last_message_body': 'Saturday works for me.',
          'last_message_data': <String, Object>{},
          'last_message_at': '2026-11-28T18:41:00+00:00',
          'unread_count': 3,
          'chat_muted': false,
          'chat_read_at': null,
        },
      ],
    );
    final summary = await chat.summary(room);
    expect(summary.unreadCount, 3);
    expect(summary.last?.room, room);
    expect(summary.last?.body, 'Saturday works for me.');
    expect(server.seen.single.target, 'rpc/group_chat_summary');
    expect(server.seen.single.body, {'group_id': 'g1'});
  });

  test('someone who left, or anyone outside the group, is refused by the '
      'crew chat\'s functions (RD006) as not a member', () async {
    server.answer = (_) => postgrestError('RD006', message: 'not_a_member');
    await expectLater(chat.summary(room), failsWith(ChatFailureKind.notMember));
    await expectLater(
      chat.send(room: room, clientId: 'c1', body: 'Hi'),
      failsWith(ChatFailureKind.notMember),
    );
    await expectLater(
      chat.markRead(room),
      failsWith(ChatFailureKind.notMember),
    );
  });

  test('an event\'s chat still makes its own calls beside it', () async {
    server.answer = (_) => (status: 204, body: null);
    await chat.delete(const ChatRoom.event('e1'), 'm1');
    await chat.delete(room, 'm1');
    expect(
      [for (final request in server.seen) request.target],
      ['rpc/delete_message', 'rpc/delete_group_message'],
    );
  });
}
