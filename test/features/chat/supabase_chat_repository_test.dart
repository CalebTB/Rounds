// The chat's requests as Supabase sees them, against a stand-in REST API:
// the columns and order read, each server function's parameters, how its
// answer is read, and every error read by SQLSTATE alone, with no answer
// at all as offline.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/supabase_chat_repository.dart';

import '../../support/fake_postgrest.dart';

const messageRow = {
  'id': 'm1',
  'event_id': 'e1',
  'user_id': 'sam',
  'kind': 'text',
  'body': 'I can. Pick you up at 4:30.',
  'client_id': 'c1',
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

  test('messages reads the newest page of the event\'s chat, naming its '
      'columns, and gives it oldest first', () async {
    final newer = {
      ...messageRow,
      'id': 'm2',
      'created_at': '2026-11-28T17:59:00+00:00',
    };
    server.answer = (request) => request.target == 'message_reactions'
        ? (status: 200, body: <Object>[])
        : (status: 200, body: [newer, messageRow]);
    final messages = await chat.messages(ChatRoom.event('e1'));

    expect([for (final message in messages) message.id], ['m1', 'm2']);
    expect(messages.first.body, 'I can. Pick you up at 4:30.');
    expect(messages.first.kind, ChatMessageKind.text);
    final request = server.seen.first;
    expect(request.target, 'event_messages');
    expect(
      request.query['select'],
      'id,event_id,user_id,kind,body,client_id,reply_to_id,data,created_at',
    );
    expect(request.query['event_id'], 'eq.e1');
    expect(
      request.query['order'],
      'created_at.desc.nullslast,id.desc.nullslast',
    );
    expect(request.query['limit'], '$chatPageSize');
    expect(request.query.containsKey('or'), isFalse);
  });

  test('messages before one reads the page sent before it, one sent at '
      'the same moment by its id', () async {
    server.answer = (request) => request.target == 'message_reactions'
        ? (status: 200, body: <Object>[])
        : (status: 200, body: [messageRow]);
    final before = ChatMessage.fromRow({
      ...messageRow,
      'id': 'm9',
      'created_at': '2026-11-28T17:58:00.123456+00:00',
    });
    await chat.messages(ChatRoom.event('e1'), before: before, limit: 30);

    final request = server.seen.first;
    expect(request.query['event_id'], 'eq.e1');
    expect(
      request.query['or'],
      '(created_at.lt."2026-11-28T17:58:00.123456Z",'
      'and(created_at.eq."2026-11-28T17:58:00.123456Z",id.lt."m9"))',
    );
    expect(
      request.query['order'],
      'created_at.desc.nullslast,id.desc.nullslast',
    );
    expect(request.query['limit'], '30');
  });

  test('messagesFrom reads on from a message, itself first, oldest first, '
      'one sent at the same moment by its id', () async {
    final newer = {
      ...messageRow,
      'id': 'm2',
      'created_at': '2026-11-28T17:59:00+00:00',
    };
    server.answer = (request) => request.target == 'message_reactions'
        ? (status: 200, body: <Object>[])
        : (status: 200, body: [messageRow, newer]);
    final from = ChatMessage.fromRow({
      ...messageRow,
      'created_at': '2026-11-28T17:58:00.123456+00:00',
    });
    final messages = await chat.messagesFrom(
      const ChatRoom.event('e1'),
      from,
      limit: 51,
    );

    expect([for (final message in messages) message.id], ['m1', 'm2']);
    final request = server.seen.first;
    expect(request.target, 'event_messages');
    expect(request.query['event_id'], 'eq.e1');
    expect(
      request.query['or'],
      '(created_at.gt."2026-11-28T17:58:00.123456Z",'
      'and(created_at.eq."2026-11-28T17:58:00.123456Z",id.gte."m1"))',
    );
    expect(request.query['order'], 'created_at.asc.nullslast,id.asc.nullslast');
    expect(request.query['limit'], '51');
  });

  test('reportedMessageIds reads the caller\'s reports that still name a '
      'message', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {'message_id': 'm1'},
        {'message_id': 'm2'},
      ],
    );
    expect(await chat.reportedMessageIds(), {'m1', 'm2'});
    final request = server.seen.single;
    expect(request.target, 'reports');
    expect(request.query['select'], 'message_id');
    expect(request.query['message_id'], 'not.is.null');
  });

  test('send passes the event, the client id and the words, and reads the '
      'row back', () async {
    server.answer = (_) => (status: 200, body: messageRow);
    final sent = await chat.send(
      room: ChatRoom.event('e1'),
      clientId: 'c1',
      body: 'I can. Pick you up at 4:30.',
    );
    expect(sent.id, 'm1');
    expect(sent.clientId, 'c1');
    final request = server.seen.single;
    expect(request.target, 'rpc/send_message');
    expect(request.body, {
      'event_id': 'e1',
      'client_id': 'c1',
      'body': 'I can. Pick you up at 4:30.',
    });
  });

  test('delete, report, mute and read call their functions', () async {
    server.answer = (request) => switch (request.target) {
      'rpc/report_message' => (status: 200, body: 'r1'),
      'rpc/set_chat_muted' => (status: 200, body: true),
      'rpc/mark_chat_read' => (status: 200, body: '2026-11-28T18:00:00+00:00'),
      _ => (status: 204, body: null),
    };
    await chat.delete(const ChatRoom.event('e1'), 'm1');
    await chat.report(const ChatRoom.event('e1'), 'm2');
    expect(await chat.setMuted(ChatRoom.event('e1'), muted: true), isTrue);
    expect(
      await chat.markRead(ChatRoom.event('e1')),
      DateTime.utc(2026, 11, 28, 18),
    );

    expect(
      [for (final request in server.seen) request.target],
      [
        'rpc/delete_message',
        'rpc/report_message',
        'rpc/set_chat_muted',
        'rpc/mark_chat_read',
      ],
    );
    expect(
      [for (final request in server.seen) request.body],
      [
        {'message_id': 'm1'},
        {'message_id': 'm2'},
        {'event_id': 'e1', 'muted': true},
        {'event_id': 'e1'},
      ],
    );
  });

  test('markRead returns null for a chat never read', () async {
    server.answer = (_) => (status: 200, body: null);
    expect(await chat.markRead(ChatRoom.event('e1')), isNull);
  });

  test('summary reads chat_summary\'s one row', () async {
    server.answer = (_) => (
      status: 200,
      body: [
        {
          'last_message_id': null,
          'last_message_kind': null,
          'last_message_user_id': null,
          'last_message_body': null,
          'last_message_data': null,
          'last_message_at': null,
          'unread_count': 0,
          'chat_muted': true,
          'chat_read_at': null,
        },
      ],
    );
    final summary = await chat.summary(ChatRoom.event('e1'));
    expect(summary.last, isNull);
    expect(summary.muted, isTrue);
    expect(server.seen.single.target, 'rpc/chat_summary');
    expect(server.seen.single.body, {'event_id': 'e1'});
  });

  test('errors are read by SQLSTATE alone', () async {
    for (final (code, kind) in [
      ('RD007', ChatFailureKind.notFound),
      ('RD015', ChatFailureKind.cancelled),
      ('RD030', ChatFailureKind.refused),
      ('23514', ChatFailureKind.refused),
    ]) {
      server.answer = (_) => postgrestError(code, message: 'event_cancelled');
      await expectLater(
        chat.send(room: ChatRoom.event('e1'), clientId: 'c1', body: 'Hi'),
        failsWith(kind),
      );
    }
    server.answer = (_) => postgrestError('RD028');
    await expectLater(
      chat.delete(const ChatRoom.event('e1'), 'm1'),
      failsWith(ChatFailureKind.notYours),
    );
    server.answer = (_) => postgrestError('RD029');
    await expectLater(
      chat.report(const ChatRoom.event('e1'), 'm1'),
      failsWith(ChatFailureKind.notReportable),
    );
  });

  test('no answer at all is offline', () async {
    await server.goOffline();
    await expectLater(
      chat.send(room: ChatRoom.event('e1'), clientId: 'c1', body: 'Hi'),
      failsWith(ChatFailureKind.offline),
    );
  });
}
