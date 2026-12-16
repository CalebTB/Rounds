// Sending in Event chat (Sprint 9, Motion 21): Send is off until there is
// something to send, and past the limit; a message goes into the phone's
// outbox before it is sent, shows at once, and leaves the outbox once the
// server has it. A failed one reads "Not sent. Tap to retry." and a tap
// sends it again with its same client id. Done when: "A message typed
// offline goes out once when the phone is back online, never twice."
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/config/chat_limits.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_outbox.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

void main() {
  testWidgets('Send is off until something other than spaces is typed, and '
      'past the limit, where the box says so', (tester) async {
    final world = ChatWorld(sam);
    world.limits.chat = const ChatLimits(messageMaxLength: 10, keepDays: 7);
    final id = world.friendsgiving();
    await world.open(tester, id);
    expect(sendAction(tester), isNull);

    await type(tester, '   ');
    expect(sendAction(tester), isNull);

    // Ten characters as the server counts them, though twenty in UTF-16.
    await type(tester, '😀' * 10);
    expect(sendAction(tester), isNotNull);
    expect(inChat(find.text(strings.chatMessageTooLong(10))), findsNothing);

    await type(tester, '😀' * 11);
    await tester.pumpAndSettle();
    expect(sendAction(tester), isNull);
    expect(inChat(find.text(strings.chatMessageTooLong(10))), findsOneWidget);
  });

  testWidgets('a message shows the moment Send is tapped, from the outbox, '
      'with a light haptic; once the server has it, it leaves the outbox', (
    tester,
  ) async {
    final haptics = recordHaptics(tester);
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(tester, id);
    final hold = world.chat.hold = Completer<void>();

    await type(tester, '  On my way. Need anything?  ');
    await tapSend(tester, settle: false);
    expect(haptics, ['HapticFeedbackType.lightImpact']);
    // Kept on the phone first, then sent with the same client id.
    expect(world.outbox.entries.single.clientId, 'client-a');
    expect(world.outbox.entries.single.authorId, sam.id);
    expect(world.outbox.entries.single.room, ChatRoom.event(id));
    await tester.pump();
    expect(world.chat.sends.single.clientId, 'client-a');
    await tester.pump(AppDurations.durationBase);
    expect(inChat(find.text('  On my way. Need anything?  ')), findsOneWidget);
    expect(inChat(find.text(strings.chatWaiting)), findsNothing);
    // The box is empty again.
    expect(sendAction(tester), isNull);

    world.chat.hold = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(world.outbox.entries, isEmpty);
    expect(world.outbox.removed, ['client-a']);
    expect(inChat(find.text('On my way. Need anything?')), findsOneWidget);
    expect(inChat(find.text('12 PM')), findsOneWidget);
    expect(world.chat.messagesIn(id).single.body, 'On my way. Need anything?');
  });

  testWidgets('offline: the banner shows, the message waits, and it goes '
      'once when the phone is back, even flipping online twice quickly', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    world.online.online = false;
    final id = world.friendsgiving();
    await world.open(tester, id);
    expect(inChat(find.text(strings.offlineBannerTitle)), findsOneWidget);
    expect(inChat(find.text(strings.chatOfflineDetail)), findsOneWidget);

    await type(tester, 'I’ll bring ice.');
    await tapSend(tester);
    expect(inChat(find.text('I’ll bring ice.')), findsOneWidget);
    expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);
    expect(world.chat.sends, isEmpty);
    expect(world.outbox.entries.single.failed, isFalse);

    world.online.online = true;
    world.online.online = false;
    world.online.online = true;
    await tester.pumpAndSettle();
    expect(world.chat.sends.map((send) => send.clientId), ['client-a']);
    expect(world.chat.messagesIn(id), hasLength(1));
    expect(world.outbox.entries, isEmpty);
    expect(inChat(find.text(strings.chatWaiting)), findsNothing);
    expect(inChat(find.text(strings.offlineBannerTitle)), findsNothing);
    expect(inChat(find.text('I’ll bring ice.')), findsOneWidget);
  });

  testWidgets('a message waiting when the chat closes still waits when it '
      'opens again, and goes once', (tester) async {
    final world = ChatWorld(sam);
    world.online.online = false;
    final id = world.friendsgiving();
    await world.open(tester, id);
    await type(tester, 'Save me a seat.');
    await tapSend(tester);

    await tester.tap(
      inChat(find.bySemanticsLabel(strings.topBarBack('Friendsgiving'))),
    );
    await tester.pumpAndSettle();
    await openChat(tester, id);
    expect(inChat(find.text('Save me a seat.')), findsOneWidget);
    expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);

    world.online.online = true;
    await tester.pumpAndSettle();
    expect(world.chat.sends, hasLength(1));
    expect(world.chat.messagesIn(id), hasLength(1));
    expect(inChat(find.text(strings.chatWaiting)), findsNothing);
  });

  testWidgets('a message waiting when the app closed goes once when it opens '
      'online, and only for the person who typed it', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.outbox.entries.addAll([
      ChatOutboxEntry(
        clientId: 'kept-sam',
        room: ChatRoom.event(id),
        authorId: sam.id,
        body: 'Typed in the tunnel',
        createdAt: central(11, 28, 11),
      ),
      ChatOutboxEntry(
        clientId: 'kept-jordan',
        room: ChatRoom.event(id),
        authorId: jordan.id,
        body: 'Jordan’s, on this phone before',
        createdAt: central(11, 28, 10),
      ),
    ]);
    await world.pump(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(world.chat.sends.map((send) => send.clientId), ['kept-sam']);
    expect(world.outbox.entries.single.clientId, 'kept-jordan');

    await openChat(tester, id);
    expect(inChat(find.text('Typed in the tunnel')), findsOneWidget);
    expect(inChat(find.text('Jordan’s, on this phone before')), findsNothing);
    expect(world.chat.sends, hasLength(1));
  });

  testWidgets('a send that fails online reads "Not sent. Tap to retry." in '
      'red, and a tap sends it again with the same client id', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(tester, id);
    world.chat.sendFailure = const ChatFailure(ChatFailureKind.offline);

    await type(tester, 'Running 5 minutes late.');
    await tapSend(tester);
    final notSent = inChat(find.text(strings.chatNotSent));
    expect(notSent, findsOneWidget);
    expect(tester.widget<Text>(notSent).style?.color, AppColors.light.danger);
    expect(world.outbox.entries.single.failed, isTrue);
    // Failed messages wait for a tap; coming back online doesn't send them.
    world.online.online = false;
    world.online.online = true;
    await tester.pumpAndSettle();
    expect(world.chat.sends, hasLength(1));

    world.chat.sendFailure = null;
    await tester.tap(notSent);
    await tester.pumpAndSettle();
    expect(world.chat.sends.map((send) => send.clientId), [
      'client-a',
      'client-a',
    ]);
    expect(inChat(find.text(strings.chatNotSent)), findsNothing);
    expect(world.chat.messagesIn(id).single.body, 'Running 5 minutes late.');
    expect(world.outbox.entries, isEmpty);
  });

  testWidgets('a message whose words the server refuses says so', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(tester, id);
    world.chat.sendFailure = const ChatFailure(ChatFailureKind.refused);
    await type(tester, 'Hello');
    await tapSend(tester);
    expect(inChat(find.text(strings.chatSendRefused)), findsOneWidget);
    expect(inChat(find.text(strings.chatNotSent)), findsOneWidget);
  });

  testWidgets('a message that can never go, the event gone for you, leaves '
      'the outbox and says so', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(tester, id);
    world.chat.sendFailure = const ChatFailure(ChatFailureKind.notFound);
    await type(tester, 'Hello');
    await tapSend(tester);
    expect(inChat(find.text(strings.chatSendFailed)), findsOneWidget);
    expect(world.outbox.entries, isEmpty);
    expect(inChat(find.text('Hello')), findsNothing);
  });
}
