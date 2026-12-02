// Sprint 9's "Done when" list, walked through the real screens on fakes,
// with friends on phones of their own (test/support/friend_phones.dart),
// one fake server, the clock at noon on Saturday, Nov 28 in Central.
//
// Each line, and where it is checked:
//
//   1. "A message sent on one phone shows on another within a couple of
//      seconds, with no pull down." The first test: Sam sends, Jordan's
//      phone, open on the chat, shows it with no pull. The fake's live
//      stream is instant; the real Realtime channel is the local stack test
//      (test/local_stack/event_chat_local_stack_test.dart, line 1) and two
//      real phones (docs/sprints/sprint-9-phone-steps.md).
//   2. "A message typed offline goes out once when the phone is back online,
//      never twice." The second test: with the server out of reach while
//      the phone is offline, as on a real phone, the chat opens from the
//      copy on the phone; typed offline, the app closed and opened twice,
//      the phone back online: one message, on Jordan's phone too.
//      The same client id sent again posts once: the local stack test, line
//      2, and supabase/tests/event_chat_flow_test.sql.
//   3. "A reported message is hidden for the reporter only, and a blocked
//      person's messages for the blocker only." The third test: the Report
//      on Sam's phone and what his thread says. The fake server has no
//      per-person reports or blocks, so who else still reads the message is
//      the database's: supabase/tests/event_chat_flow_test.sql, the local
//      stack test, line 3, and a phone step.
//   4. "Seven days after the event ends the messages are gone from the
//      server. Cancelling removes them at once." The fourth and fifth
//      tests: the notice counting down to the last day, and a cancelled
//      event's chat reading as grey lines with no box. The deleting is the
//      server's: supabase/tests/chat_lines_and_clear_test.sql, the local
//      stack test, line 4, and a phone step.
//   5. "A muted chat sends no push." The sixth test: the bell, its Muted
//      pill, and the mute still on after the app is opened again. Whether a
//      push goes is supabase/tests/chat_pushes_test.sql; a real push needs
//      Firebase (a phone step, waiting on it).
//   6. "Someone outside the group can't read or post." The seventh test: a
//      chat the server won't read reads as a failure with no message box,
//      and nothing is posted. What the server refuses is supabase/tests/
//      event_chat_access_test.sql and the local stack test, line 6.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/chat/chat_failure.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_id_maker.dart';
import '../../support/fake_time_zone.dart';
import '../../support/friend_phones.dart';
import 'chat_menu_kit.dart' show openMenu, menuItem, sheetButton;
import 'chat_test_kit.dart';

/// Friendsgiving, Jordan's, on the phones' server, at 5 PM tonight.
String friendsgivingOn(FriendPhones phones) => phones.events.addEvent(
  groupId: phones.groupId,
  creatorId: jordan.id,
  title: 'Friendsgiving',
  start: StartsAt(central(11, 28, 17)),
  dayZone: FakeTimeZone.central,
);

/// Closes the chat with its back button and opens it again from Home.
Future<void> reopen(WidgetTester tester, String id) async {
  await tester.tap(
    inChat(find.bySemanticsLabel(strings.topBarBack('Friendsgiving'))),
  );
  await tester.pumpAndSettle();
  await openChat(tester, id);
}

void main() {
  testWidgets('line 1: a message sent on one phone shows on another, with no '
      'pull down', (tester) async {
    final phones = FriendPhones(clock: FakeClock(noonInCentral));
    final id = friendsgivingOn(phones);
    final sams = FriendPhone(sam, FakeTimeZone.central);
    final jordans = FriendPhone(jordan, FakeTimeZone.central);

    await phones.restart(tester, jordans);
    await openChat(tester, id);
    expect(inChat(find.text(strings.chatEmptyTitle)), findsOneWidget);
    final reads = phones.chat.messageReads;

    await phones.restart(tester, sams);
    await openChat(tester, id);
    await type(tester, 'Bringing the cards');
    await tapSend(tester);

    await phones.show(tester, jordans);
    expect(inChat(find.text('Bringing the cards')), findsOneWidget);
    expect(inChat(find.text(strings.chatEmptyTitle)), findsNothing);
    // It read the thread again because it heard a change, not because
    // anyone pulled.
    expect(phones.chat.messageReads, greaterThan(reads));
  });

  testWidgets('line 2: a message typed offline goes out once when the phone '
      'is back online, never twice, though the app was closed', (tester) async {
    final phones = FriendPhones(clock: FakeClock(noonInCentral));
    final id = friendsgivingOn(phones);
    // Each phone picks its own client ids, as real phones do.
    final sams = FriendPhone(
      sam,
      FakeTimeZone.central,
      ids: FakeIdMaker(['sam-1', 'sam-2']),
    );
    final jordans = FriendPhone(
      jordan,
      FakeTimeZone.central,
      ids: FakeIdMaker(['jordan-1', 'jordan-2']),
    );
    await phones.restart(tester, jordans);
    await openChat(tester, id);
    await type(tester, 'Who is coming?');
    await tapSend(tester);
    // Sam has read the chat online before, as in step 1 on the phones.
    await phones.restart(tester, sams);
    await openChat(tester, id);

    // Offline, the server is out of reach, as on a real phone: the chat
    // opens from the copy on the phone, with a working box.
    sams.online.online = false;
    await phones.restart(tester, sams);
    await openChat(tester, id);
    expect(inChat(find.text('Who is coming?')), findsOneWidget);
    expect(inChat(find.text(strings.chatLoadFailedTitle)), findsNothing);
    await type(tester, 'Save me a seat');
    await tapSend(tester);
    expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);
    expect(phones.chat.messagesIn(id), hasLength(1));

    // Closed and opened again, still without a connection: still waiting.
    for (var i = 0; i < 2; i++) {
      await phones.restart(tester, sams);
      await openChat(tester, id);
      expect(inChat(find.text('Who is coming?')), findsOneWidget);
      expect(inChat(find.text('Save me a seat')), findsOneWidget);
      expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);
      expect(phones.chat.messagesIn(id), hasLength(1));
    }

    // Back online, with the connection flickering as it does.
    sams.online.online = true;
    sams.online.online = false;
    sams.online.online = true;
    await tester.pumpAndSettle();
    List<String> seats() => [
      for (final message in phones.chat.messagesIn(id))
        if (message.body == 'Save me a seat') message.id,
    ];
    expect(seats(), hasLength(1));
    expect(phones.chat.messagesIn(id), hasLength(2));
    expect(inChat(find.text(strings.chatWaiting)), findsNothing);
    expect(sams.chatOutbox.entries, isEmpty);

    // Opened once more: nothing is sent a second time.
    await phones.restart(tester, sams);
    expect(seats(), hasLength(1));

    await phones.show(tester, jordans);
    expect(inChat(find.text('Save me a seat')), findsOneWidget);
  });

  testWidgets('line 3: a reported message is replaced by "You reported this '
      'message" for the person who reported it', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Something rude', central(11, 28, 11));
    world.say(id, jordan, 'Door’s open', central(11, 28, 11, 30));
    await world.open(tester, id);

    await openMenu(tester, 'Something rude');
    await tester.tap(menuItem(strings.chatReport));
    await tester.pumpAndSettle();
    await tester.tap(sheetButton(strings.chatReportConfirm));
    await tester.pumpAndSettle();

    expect(world.chat.reports, hasLength(1));
    expect(inChat(find.text('Something rude')), findsNothing);
    expect(inChat(find.text(strings.chatReportedMessage)), findsOneWidget);
    // Only that message; the sender's others stay.
    expect(inChat(find.text('Door’s open')), findsOneWidget);
    // And it stays hidden when the chat is opened again.
    await reopen(tester, id);
    expect(inChat(find.text('Something rude')), findsNothing);
    expect(inChat(find.text(strings.chatReportedMessage)), findsOneWidget);
  });

  testWidgets('line 4: after the event the notice counts down to the day '
      'the server clears the chat', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Great night', central(11, 28, 21));

    // During the event and before it: the promise.
    await world.open(tester, id);
    expect(inChat(find.text(strings.chatClearsAfter(7))), findsOneWidget);

    // The event ended at midnight on Nov 29; Dec 5 is its last day.
    world.clock.current = central(11, 30, 12);
    await reopen(tester, id);
    expect(inChat(find.text(strings.chatClearsIn(5))), findsOneWidget);

    world.clock.current = central(12, 5, 9);
    await reopen(tester, id);
    expect(inChat(find.text(strings.chatClearsIn(0))), findsOneWidget);
  });

  testWidgets('line 4: a cancelled event\'s chat reads as its grey line, '
      'with no message box', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving(cancelled: true);
    // What the server leaves after a cancel: the old messages gone, and
    // one grey line.
    world.chat.addLine(
      id,
      ChatLineCancelled(actorId: jordan.id, actorName: 'Jordan'),
      sentAt: central(11, 28, 9),
    );
    await world.open(tester, id);
    expect(inChat(find.text('Jordan cancelled the event')), findsOneWidget);
    expect(inChat(find.byType(EditableText)), findsNothing);
    expect(world.chat.sends, isEmpty);
  });

  testWidgets('line 5: the bell mutes the chat, the Muted pill shows, and '
      'the mute is still on when the chat is opened again', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(tester, id);
    expect(inChat(find.text(strings.chatMuted)), findsNothing);

    await tester.tap(inChat(find.bySemanticsLabel(strings.chatMute)));
    await tester.pumpAndSettle();
    expect(world.chat.mutes.last, (eventId: id, muted: true));
    expect(inChat(find.text(strings.chatMuted)), findsOneWidget);

    await reopen(tester, id);
    expect(inChat(find.text(strings.chatMuted)), findsOneWidget);
    expect(inChat(find.bySemanticsLabel(strings.chatUnmute)), findsOneWidget);
  });

  testWidgets('line 6: when the server won\'t let someone read the chat, '
      'the screen says so, has no message box and posts nothing', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Only for the group', central(11, 28, 11));
    world.chat.messagesFailure = const ChatFailure(ChatFailureKind.notMember);
    await world.open(tester, id);

    expect(inChat(find.text('Only for the group')), findsNothing);
    expect(inChat(find.text(strings.chatLoadFailedTitle)), findsOneWidget);
    expect(inChat(find.byType(EditableText)), findsNothing);
    expect(world.chat.sends, isEmpty);
  });
}
