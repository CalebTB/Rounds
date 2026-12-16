// Chat piece 2, Part B (Builds 20 and 21): the chat code takes a room, an
// event's chat or a group's crew chat. Rooms compare by what they are and
// their id; an event's chat keeps the keys and rows it had before, so the
// copies and waiting messages a phone kept on the build before still read
// back, and a waiting message still sends.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_outbox_controller.dart';
import 'package:rounds/features/chat/chat_providers.dart';
import 'package:rounds/features/chat/chat_thread_copy.dart';
import 'package:rounds/features/chat/shared_preferences_chat_outbox.dart';
import 'package:rounds/features/chat/shared_preferences_chat_thread_copies.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_online_status.dart';
import 'chat_test_kit.dart';

/// A copy of the event `e1`'s chat as the build before Chat piece 2 wrote
/// it: one message from Riley, its row naming the event.
String _copyKeptBefore() => jsonEncode({
  'messages': [
    {
      'id': 'm1',
      'event_id': 'e1',
      'user_id': riley.id,
      'kind': 'text',
      'body': 'Bringing pie',
      'client_id': 'c-old',
      'reply_to_id': null,
      'data': null,
      'created_at': '2026-11-28T17:00:00.000Z',
    },
  ],
  'reported': <String>[],
  'muted': false,
  'clears_at': '2026-12-05T06:00:00.000Z',
});

/// Sam's message waiting to send in the event `e1`'s chat, as the build
/// before Chat piece 2 kept it.
String _outboxKeptBefore() => jsonEncode([
  {
    'client_id': 'c-waiting',
    'event_id': 'e1',
    'author_id': sam.id,
    'body': 'On my way',
    'created_at': '2026-11-28T17:30:00.000Z',
    'failed': false,
  },
]);

void main() {
  group('a room', () {
    test('is equal to the same kind of room with the same id', () {
      expect(const ChatRoom.event('e1'), const ChatRoom.event('e1'));
      expect(
        const ChatRoom.event('e1').hashCode,
        const ChatRoom.event('e1').hashCode,
      );
      expect(const ChatRoom.group('g1'), const ChatRoom.group('g1'));
      expect(
        const ChatRoom.group('g1').hashCode,
        const ChatRoom.group('g1').hashCode,
      );
      expect(const ChatRoom.event('e1'), isNot(const ChatRoom.event('e2')));
      // An event and a group never meet, even with the same id.
      expect(const ChatRoom.event('x'), isNot(const ChatRoom.group('x')));
      // Rooms built apart key one provider alike.
      const ids = ['x', 'x'];
      expect({
        for (final id in ids) ...[ChatRoom.event(id), ChatRoom.group(id)],
      }, hasLength(2));
    });

    test('says its event or its group', () {
      const event = ChatRoom.event('e1');
      const crew = ChatRoom.group('g1');
      expect((event.eventId, event.groupId), ('e1', null));
      expect((crew.eventId, crew.groupId), (null, 'g1'));
    });

    test("keeps an event's key as before, and a group's apart", () {
      expect(const ChatRoom.event('e1').storageKey, 'e1');
      expect(const ChatRoom.group('g1').storageKey, 'group:g1');
    });

    test('is a row\'s event_id or group_id, and back', () {
      expect(const ChatRoom.event('e1').toRow(), {'event_id': 'e1'});
      expect(const ChatRoom.group('g1').toRow(), {'group_id': 'g1'});
      expect(ChatRoom.fromRow({'event_id': 'e1'}), const ChatRoom.event('e1'));
      expect(ChatRoom.fromRow({'group_id': 'g1'}), const ChatRoom.group('g1'));
      expect(() => ChatRoom.fromRow({'id': 'm1'}), throwsFormatException);
    });
  });

  group("the phone's copies", () {
    test("keep an event's chat under the key the build before used", () {
      expect(
        SharedPreferencesChatThreadCopies.keyFor(
          personId: 'sam',
          room: const ChatRoom.event('e1'),
        ),
        'chat_copy:sam:e1',
      );
      expect(
        SharedPreferencesChatThreadCopies.keyFor(
          personId: 'sam',
          room: const ChatRoom.group('g1'),
        ),
        'chat_copy:sam:group:g1',
      );
    });

    test('read back a copy the build before kept', () async {
      SharedPreferences.setMockInitialValues({
        'chat_copy:sam:e1': _copyKeptBefore(),
      });
      const copies = SharedPreferencesChatThreadCopies();

      final copy = await copies.read(
        personId: 'sam',
        room: const ChatRoom.event('e1'),
      );

      final message = copy!.messages.single;
      expect(message.id, 'm1');
      expect(message.room, const ChatRoom.event('e1'));
      expect(message.body, 'Bringing pie');
      // A crew chat's copy is its own.
      expect(
        await copies.read(personId: 'sam', room: const ChatRoom.group('e1')),
        isNull,
      );
    });

    test("keep a crew chat's messages with their group", () async {
      SharedPreferences.setMockInitialValues({});
      const copies = SharedPreferencesChatThreadCopies();
      const crew = ChatRoom.group('g1');
      final copy = ChatThreadCopy.fromJson(
        jsonDecode(_copyKeptBefore()) as Map<String, dynamic>,
      );
      final crewCopy = ChatThreadCopy(
        messages: [
          for (final message in copy.messages)
            ChatMessage.fromRow({
              ...message.toRow()..remove('event_id'),
              ...crew.toRow(),
            }),
        ],
        reported: const {},
        muted: false,
        clearsAt: null,
      );

      await copies.keep(personId: 'sam', room: crew, copy: crewCopy);

      final read = await copies.read(personId: 'sam', room: crew);
      expect(read!.messages.single.room, crew);
      expect(
        await copies.read(personId: 'sam', room: const ChatRoom.event('g1')),
        isNull,
      );
    });
  });

  group('the outbox', () {
    test('reads back a waiting message the build before kept', () async {
      SharedPreferences.setMockInitialValues({
        SharedPreferencesChatOutbox.outboxKey: _outboxKeptBefore(),
      });

      final entry = (await const SharedPreferencesChatOutbox().all()).single;

      expect(entry.clientId, 'c-waiting');
      expect(entry.room, const ChatRoom.event('e1'));
      expect(entry.body, 'On my way');
      expect(entry.toJson()['event_id'], 'e1');
      expect(entry.toJson().containsKey('group_id'), isFalse);
    });

    test("keeps a crew chat's waiting message with its group", () async {
      SharedPreferences.setMockInitialValues({});
      const outbox = SharedPreferencesChatOutbox();
      final entry = ChatOutboxEntry(
        clientId: 'c-crew',
        room: const ChatRoom.group('g1'),
        authorId: sam.id,
        body: 'Who is in for Friday?',
        createdAt: DateTime.utc(2026, 12, 13, 18),
      );

      await outbox.put(entry);

      expect((await outbox.all()).single, entry);
    });

    test(
      'sends a waiting message the build before kept, to its event',
      () async {
        SharedPreferences.setMockInitialValues({
          SharedPreferencesChatOutbox.outboxKey: _outboxKeptBefore(),
        });
        final chat = FakeChatRepository(
          caller: () => sam.id,
          now: () => noonInCentral,
        );
        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(FakeAuth.signedInAs(sam)),
            chatRepositoryProvider.overrideWithValue(chat),
            chatOutboxProvider.overrideWithValue(
              const SharedPreferencesChatOutbox(),
            ),
            onlineStatusProvider.overrideWithValue(FakeOnlineStatus()),
            clockProvider.overrideWithValue(FakeClock(noonInCentral)),
          ],
        );
        addTearDown(container.dispose);
        container.listen(isOnlineProvider, (_, _) {});
        await pumpEventQueue();

        final result = await container
            .read(chatOutboxControllerProvider.notifier)
            .attempt('c-waiting');

        expect(result.outcome, ChatSendOutcome.sent);
        expect(chat.sends.single.eventId, 'e1');
        expect(chat.messagesIn('e1').single.body, 'On my way');
        expect(await const SharedPreferencesChatOutbox().all(), isEmpty);
      },
    );
  });
}
