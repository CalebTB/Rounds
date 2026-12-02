// The New line (MvpChat; Sprint 9's decision 18): it goes above the first
// message after the read before this visit, as the opening mark returns
// it, however the opening mark, the thread's reads and the live channel's
// join signal interleave. Phone finding 4 of Sprint 9's run on a real
// iPhone (Dec 2): Realtime's channel fires as it joins, which read the
// thread again, and that read marked the chat read a second time while
// the first mark was still on its way, so the New line used the later
// time and never showed.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';

/// Sam's phone with Friendsgiving's chat, last read at 11:30, Riley's
/// message at 11:15 and Jordan's at 11:45, the channel signalling as it
/// joins, as Realtime's does. The clock is at noon.
({ChatWorld world, String id}) unreadChat() {
  final world = ChatWorld(sam);
  final id = world.friendsgiving();
  world.say(id, riley, 'Bringing rolls.', central(11, 28, 11, 15));
  world.say(id, jordan, 'Who is bringing pie?', central(11, 28, 11, 45));
  world.chat
    ..readAt[id] = central(11, 28, 11, 30)
    ..signalsOnJoin = true;
  return (world: world, id: id);
}

double topOf(WidgetTester tester, String text) =>
    tester.getTopLeft(inChat(find.text(text))).dy;

/// The New line shows once, between Riley's read message and Jordan's
/// unread one.
void expectNewLineAboveJordans(WidgetTester tester) {
  expect(inChat(find.text(strings.chatNew)), findsOneWidget);
  expect(
    topOf(tester, strings.chatNew),
    greaterThan(topOf(tester, 'Bringing rolls.')),
  );
  expect(
    topOf(tester, strings.chatNew),
    lessThan(topOf(tester, 'Who is bringing pie?')),
  );
}

void main() {
  testWidgets('the join signal fires while the opening mark is on its way: '
      'the line still uses the read from before this visit', (tester) async {
    final chat = unreadChat();
    final marking = Completer<void>();
    chat.world.chat.markReadHold = marking;

    await chat.world.open(tester, chat.id, settle: false);
    // The join signal has read the thread again; the opening mark hasn't
    // answered yet.
    await tester.pump();
    await tester.pump();
    expect(chat.world.chat.listening, [chat.id]);
    final marksBeforeAnswer = chat.world.chat.reads.length;

    marking.complete();
    await tester.pumpAndSettle();

    expectNewLineAboveJordans(tester);
    expect(marksBeforeAnswer, 1, reason: 'one opening mark, never two');
  });

  testWidgets('the opening mark answers first, and the join signal reads '
      'and marks again before the first read lands: the line stays', (
    tester,
  ) async {
    final chat = unreadChat();
    final reading = Completer<void>();
    chat.world.chat.messagesHold = reading;

    await chat.world.open(tester, chat.id, settle: false);
    await tester.pump();
    await tester.pump();

    reading.complete();
    await tester.pumpAndSettle();

    // The join's read marked it read again, after the opening mark.
    expect(chat.world.chat.reads.length, greaterThan(1));
    expectNewLineAboveJordans(tester);
  });

  testWidgets('the join signal comes after the thread landed, and marks '
      'again: the line stays, and stays as messages arrive', (tester) async {
    final chat = unreadChat()..world.chat.signalsOnJoin = false;
    await chat.world.open(tester, chat.id);
    expectNewLineAboveJordans(tester);

    // A late join signal, then a friend's message heard live.
    chat.world.chat.announce(chat.id);
    await tester.pumpAndSettle();
    chat.world.say(chat.id, alex, 'I have pie.', noonInCentral);
    chat.world.chat.announce(chat.id);
    await tester.pumpAndSettle();

    expect(chat.world.chat.reads.length, greaterThan(1));
    expectNewLineAboveJordans(tester);
    expect(inChat(find.text('I have pie.')), findsOneWidget);
  });
}
