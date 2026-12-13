// The outbox's sending, on its own (Sprint 9; Caleb, Dec 2: waiting
// messages are kept on the phone): a message goes into the phone's outbox
// before it is sent; one send at a time per message, with the same client
// id every try; the app-wide sender sends the signed-in person's waiting
// messages, oldest first, when the phone is back online, never another
// person's and never a failed one; one that can never go is dropped.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/auth_providers.dart';
import 'package:rounds/core/clock/clock_provider.dart';
import 'package:rounds/core/connectivity/connectivity_providers.dart';
import 'package:rounds/core/ids/id_maker_provider.dart';
import 'package:rounds/features/chat/chat_failure.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_outbox_controller.dart';
import 'package:rounds/features/chat/chat_outbox_sending.dart';
import 'package:rounds/features/chat/chat_providers.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_room.dart';

import '../../support/fake_auth.dart';
import '../../support/fake_chat_outbox.dart';
import '../../support/fake_chat_repository.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_online_status.dart';
import 'chat_test_kit.dart';

class Phone {
  Phone({bool online = true, List<ChatOutboxEntry> kept = const []})
    : online = FakeOnlineStatus(online: online),
      outbox = FakeChatOutbox(kept) {
    chat = FakeChatRepository(
      caller: () => auth.current?.id,
      now: () => noonInCentral,
    );
    container = ProviderContainer(
      overrides: [
        authServiceProvider.overrideWithValue(auth),
        chatRepositoryProvider.overrideWithValue(chat),
        chatOutboxProvider.overrideWithValue(outbox),
        onlineStatusProvider.overrideWithValue(this.online),
        idMakerProvider.overrideWithValue(FakeIdMaker(['c1', 'c2', 'c3'])),
        clockProvider.overrideWithValue(FakeClock(noonInCentral)),
      ],
    );
    addTearDown(container.dispose);
  }

  final auth = FakeAuth.signedInAs(sam);
  final FakeOnlineStatus online;
  final FakeChatOutbox outbox;
  late final FakeChatRepository chat;
  late final ProviderContainer container;

  ChatOutboxController get controller =>
      container.read(chatOutboxControllerProvider.notifier);

  /// Lets the phone hear whether it is online.
  Future<void> listen() async {
    container.listen(isOnlineProvider, (_, _) {});
    await pumpEventQueue();
  }

  /// Starts the app-wide sender, as the tab shell does.
  Future<void> startSender() async {
    container.listen(chatOutboxSenderProvider, (_, _) {});
    await pumpEventQueue();
  }
}

ChatOutboxEntry kept(
  String id,
  String authorId,
  DateTime at, {
  bool failed = false,
}) => ChatOutboxEntry(
  clientId: id,
  room: ChatRoom.event('e1'),
  authorId: authorId,
  body: id,
  createdAt: at,
  failed: failed,
);

void main() {
  test('a reply and its mentions wait with the message and go out with '
      'it (chat piece 1)', () async {
    final phone = Phone(online: false);
    await phone.listen();
    await phone.controller.write(
      ChatRoom.event('e1'),
      'On it @Riley',
      replyToId: 'm1',
      mentions: [riley.id],
    );
    final waiting = phone.outbox.entries.single;
    expect(waiting.replyToId, 'm1');
    expect(waiting.mentions, [riley.id]);
    expect(phone.chat.sends, isEmpty);

    phone.online.online = true;
    await pumpEventQueue();
    await phone.controller.attempt('c1');
    final sent = phone.chat.sends.single;
    expect(sent.replyToId, 'm1');
    expect(sent.mentions, [riley.id]);
    final message = phone.chat.messagesIn('e1').single;
    expect(message.replyToId, 'm1');
    expect(message.mentions, [riley.id]);
  });

  test('a waiting reply whose original was deleted goes as a plain message, '
      'keeping its mentions (chat piece 1)', () async {
    final phone = Phone(online: false);
    await phone.listen();
    await phone.controller.write(
      ChatRoom.event('e1'),
      'On it @Riley',
      replyToId: 'm1',
      mentions: [riley.id],
    );
    phone.chat.deleted.add('m1');

    phone.online.online = true;
    await pumpEventQueue();
    final result = await phone.controller.attempt('c1');

    expect(result.outcome, ChatSendOutcome.sent);
    expect(phone.chat.sends.map((send) => send.replyToId), ['m1', null]);
    expect(phone.chat.sends.map((send) => send.clientId), ['c1', 'c1']);
    final message = phone.chat.messagesIn('e1').single;
    expect(message.isReply, isFalse);
    expect(message.mentions, [riley.id]);
    expect(phone.outbox.entries, isEmpty);
  });

  test('a failed reply whose original was deleted since goes without the '
      'reply when tried again', () async {
    final phone = Phone();
    await phone.listen();
    phone.chat.sendFailure = const ChatFailure(ChatFailureKind.offline);
    final first = await phone.controller.write(
      ChatRoom.event('e1'),
      'Sure',
      replyToId: 'm1',
    );
    expect(first?.outcome, ChatSendOutcome.failed);
    phone.chat.sendFailure = null;
    phone.chat.deleted.add('m1');

    final result = await phone.controller.attempt('c1');

    expect(result.outcome, ChatSendOutcome.sent);
    expect(phone.chat.sends.last.replyToId, isNull);
    expect(phone.chat.messagesIn('e1').single.isReply, isFalse);
  });

  test('a message is kept on the phone before it is sent, and leaves once '
      'the server has it', () async {
    final phone = Phone();
    await phone.listen();
    final hold = phone.chat.hold = Completer<void>();
    final sending = phone.controller.write(ChatRoom.event('e1'), 'Hello');
    await pumpEventQueue();
    expect(phone.outbox.entries.single.clientId, 'c1');
    expect(phone.outbox.entries.single.authorId, sam.id);
    expect(phone.chat.sends.single.clientId, 'c1');
    expect(phone.container.read(chatOutboxControllerProvider).sending, {'c1'});
    phone.chat.hold = null;
    hold.complete();
    final result = await sending;
    expect(result?.outcome, ChatSendOutcome.sent);
    expect(phone.outbox.entries, isEmpty);
    expect(phone.container.read(chatOutboxControllerProvider).entries, isEmpty);
  });

  test('offline, a message waits and nothing is sent', () async {
    final phone = Phone(online: false);
    await phone.listen();
    final result = await phone.controller.write(ChatRoom.event('e1'), 'Hello');
    expect(result?.outcome, ChatSendOutcome.waiting);
    expect(phone.chat.sends, isEmpty);
    expect(phone.outbox.entries.single.failed, isFalse);
  });

  test(
    'a message already on its way isn\'t sent again at the same time',
    () async {
      final phone = Phone(online: false);
      await phone.listen();
      await phone.controller.write(ChatRoom.event('e1'), 'Hello');
      phone.online.online = true;
      await pumpEventQueue();
      final hold = phone.chat.hold = Completer<void>();
      final first = phone.controller.attempt('c1');
      final second = phone.controller.attempt('c1');
      final drained = phone.controller.drain();
      phone.chat.hold = null;
      hold.complete();
      await Future.wait([first, second, drained]);
      expect(phone.chat.sends.map((send) => send.clientId), ['c1']);
    },
  );

  test(
    'back online, the sender sends the signed-in person\'s waiting '
    'messages oldest first, once each, not another\'s or a failed one',
    () async {
      final phone = Phone(
        online: false,
        kept: [
          kept('later', sam.id, central(11, 28, 11)),
          kept('earlier', sam.id, central(11, 28, 10)),
          kept('jordans', jordan.id, central(11, 28, 9)),
          kept('failed', sam.id, central(11, 28, 8), failed: true),
        ],
      );
      await phone.startSender();
      expect(phone.chat.sends, isEmpty);

      phone.online.online = true;
      phone.online.online = false;
      phone.online.online = true;
      await pumpEventQueue();
      expect(phone.chat.sends.map((send) => send.clientId), [
        'earlier',
        'later',
      ]);
      expect(
        phone.outbox.entries.map((entry) => entry.clientId),
        unorderedEquals(['jordans', 'failed']),
      );
    },
  );

  test('the sender sends what was kept when the app starts online', () async {
    final phone = Phone(kept: [kept('kept', sam.id, central(11, 28, 10))]);
    await phone.startSender();
    expect(phone.chat.sends.map((send) => send.clientId), ['kept']);
    expect(phone.outbox.entries, isEmpty);
  });

  test('a send that fails online is marked failed; one that can never go is '
      'dropped', () async {
    final phone = Phone();
    await phone.listen();
    phone.chat.sendFailure = const ChatFailure(ChatFailureKind.offline);
    final failed = await phone.controller.write(ChatRoom.event('e1'), 'Hello');
    expect(failed?.outcome, ChatSendOutcome.failed);
    expect(phone.outbox.entries.single.failed, isTrue);

    phone.chat.sendFailure = const ChatFailure(ChatFailureKind.notMember);
    final dropped = await phone.controller.attempt('c1');
    expect(dropped.outcome, ChatSendOutcome.dropped);
    expect(dropped.failure, ChatFailureKind.notMember);
    expect(phone.outbox.entries, isEmpty);
    expect(phone.chat.sends.map((send) => send.clientId), ['c1', 'c1']);
  });

  test('when the phone\'s storage fails, the message still goes', () async {
    final phone = Phone();
    await phone.listen();
    phone.outbox.failure = Exception('storage');
    final result = await phone.controller.write(ChatRoom.event('e1'), 'Hello');
    expect(result?.outcome, ChatSendOutcome.sent);
    expect(phone.chat.sends, hasLength(1));
  });
}
