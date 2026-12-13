// A chat with no connection, as a real phone has it: the server out of
// reach, every read failing as a dropped connection does. Phone finding 5
// of Sprint 9's run on a real iPhone (Dec 2): going offline replaced the
// chat with "Couldn't load this chat", opened online or offline, so
// nothing could be typed or queued. The old tests passed because the fake
// server still answered with the phone offline.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/chat/chat_failure.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_thread_controller.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

/// Sam's phone with Friendsgiving's chat holding Jordan's and Riley's
/// messages.
({ChatWorld world, String id}) friendsgivingChat() {
  final world = ChatWorld(sam);
  final id = world.friendsgiving();
  world.say(id, jordan, 'Who is bringing pie?', central(11, 28, 11, 15));
  world.say(id, riley, 'Bringing rolls.', central(11, 28, 11, 45));
  return (world: world, id: id);
}

/// The thread shows its messages, the offline banner shows, and the box
/// takes a message and keeps it waiting in the outbox.
Future<void> expectThreadAndWaitingSend(
  WidgetTester tester,
  ChatWorld world,
) async {
  expect(inChat(find.text(strings.chatLoadFailedTitle)), findsNothing);
  expect(inChat(find.text('Who is bringing pie?')), findsOneWidget);
  expect(inChat(find.text('Bringing rolls.')), findsOneWidget);
  expect(inChat(find.text(strings.offlineBannerTitle)), findsOneWidget);

  await type(tester, 'Save me a seat');
  expect(sendAction(tester), isNotNull);
  await tapSend(tester);
  expect(inChat(find.text('Save me a seat')), findsOneWidget);
  expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);
  expect(world.outbox.entries.single.body, 'Save me a seat');
  expect(world.outbox.entries.single.failed, isFalse);
  expect(
    world.chat.messagesIn(world.events.eventWith('friendsgiving')!.id),
    hasLength(2),
  );
}

/// What the phone does as the connection drops with the chat open: the
/// app steps out of the front for Control Center, the phone says it is
/// offline, and Realtime's channel tries again.
Future<void> dropConnection(
  WidgetTester tester,
  ChatWorld world,
  String id,
) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  await tester.pump();
  world.online.online = false;
  await tester.pump();
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pump();
  world.chat.announce(id);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() {
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  testWidgets('loaded online, then the connection drops: the thread and '
      'its box stay, and a send waits', (tester) async {
    final chat = friendsgivingChat();
    await chat.world.open(tester, chat.id);
    expect(inChat(find.text('Who is bringing pie?')), findsOneWidget);

    const dropped = ChatFailure(ChatFailureKind.offline);
    chat.world.chat
      ..messagesFailure = dropped
      ..reportedFailure = dropped
      ..readFailure = dropped
      ..summaryFailure = dropped;
    await dropConnection(tester, chat.world, chat.id);

    await expectThreadAndWaitingSend(tester, chat.world);
  });

  testWidgets("the chat's state made again while offline, after it "
      'loaded: it comes back from the copy on the phone, not "Couldn\'t '
      'load"', (tester) async {
    final chat = friendsgivingChat()..world.serverFollowsConnection();
    await chat.world.open(tester, chat.id);
    await dropConnection(tester, chat.world, chat.id);

    ProviderScope.containerOf(
      tester.element(find.byType(ChatScreen)),
    ).invalidate(chatThreadProvider(ChatRoom.event(chat.id)));
    await tester.pumpAndSettle();

    await expectThreadAndWaitingSend(tester, chat.world);
  });

  testWidgets('opened offline: the last thread read shows from the copy on '
      'the phone, with a working box', (tester) async {
    final chat = friendsgivingChat()..world.serverFollowsConnection();
    await chat.world.open(tester, chat.id);
    await tester.tap(
      inChat(find.bySemanticsLabel(strings.topBarBack('Friendsgiving'))),
    );
    await tester.pumpAndSettle();

    chat.world.online.online = false;
    await tester.pump();
    await openChat(tester, chat.id);

    await expectThreadAndWaitingSend(tester, chat.world);
    // Offline, the chat couldn't be marked read: no New line.
    expect(inChat(find.text(strings.chatNew)), findsNothing);
  });

  testWidgets('opened offline from the copy, then back online: the waiting '
      'message goes exactly once, and the thread reads the server again', (
    tester,
  ) async {
    final chat = friendsgivingChat()..world.serverFollowsConnection();
    await chat.world.open(tester, chat.id);
    await tester.tap(
      inChat(find.bySemanticsLabel(strings.topBarBack('Friendsgiving'))),
    );
    await tester.pumpAndSettle();
    chat.world.online.online = false;
    await tester.pump();
    await openChat(tester, chat.id);
    await expectThreadAndWaitingSend(tester, chat.world);
    // Meanwhile, on the server, Alex wrote.
    chat.world.say(chat.id, alex, 'I have pie.', central(11, 28, 11, 55));

    // Back, flickering as a connection does, and Realtime joins again.
    chat.world.online.online = true;
    chat.world.online.online = false;
    chat.world.online.online = true;
    await tester.pumpAndSettle();
    chat.world.chat.announce(chat.id);
    await tester.pumpAndSettle();

    final sent = [
      for (final message in chat.world.chat.messagesIn(chat.id))
        if (message.body == 'Save me a seat') message,
    ];
    expect(sent, hasLength(1));
    expect(chat.world.outbox.entries, isEmpty);
    expect(inChat(find.text('Save me a seat')), findsOneWidget);
    expect(inChat(find.text(strings.chatWaiting)), findsNothing);
    expect(inChat(find.text('I have pie.')), findsOneWidget);
    expect(inChat(find.text(strings.offlineBannerTitle)), findsNothing);
  });

  testWidgets('every read online replaces the copy: a chat cleared on the '
      "server is cleared in it, and a read that fails doesn't touch it", (
    tester,
  ) async {
    final chat = friendsgivingChat()..world.serverFollowsConnection();
    await chat.world.open(tester, chat.id);
    expect(chat.world.copies.of(sam.id, chat.id)!.messages, hasLength(2));

    // The 7-day clear runs on the server; the chat hears it and reads
    // again.
    chat.world.chat.clear(chat.id);
    await tester.pumpAndSettle();
    expect(chat.world.copies.of(sam.id, chat.id)!.messages, isEmpty);

    final writes = chat.world.copies.kept.length;
    await dropConnection(tester, chat.world, chat.id);
    expect(chat.world.copies.kept, hasLength(writes));
    expect(chat.world.copies.of(sam.id, chat.id)!.messages, isEmpty);
  });

  testWidgets('no copy and no connection: "Couldn\'t load this chat" with '
      'the offline banner', (tester) async {
    final chat = friendsgivingChat()..world.serverFollowsConnection();
    chat.world.online.online = false;
    await chat.world.open(tester, chat.id);

    expect(inChat(find.text(strings.chatLoadFailedTitle)), findsOneWidget);
    expect(inChat(find.text(strings.offlineBannerTitle)), findsOneWidget);
  });
}
