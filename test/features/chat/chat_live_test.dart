// Event chat live (Sprint 9's Done when: "A message sent on one phone
// shows on another within a couple of seconds, with no pull down"): the
// thread reads again on each change heard while it shows, keeps what shows
// while it does, marks the chat read again, and stops listening when it
// closes. The view stays at the newest message only if it was there.
// The fake repository's live stream stands in for Realtime.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_scroll_controller.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/fake_clock.dart';
import '../../support/fake_time_zone.dart';
import '../../support/friend_phones.dart';
import 'chat_test_kit.dart';

/// The thread's scroll view: the one that scrolls in reverse.
final thread = inChat(
  find.byWidgetPredicate(
    (widget) => widget is SingleChildScrollView && widget.reverse,
  ),
);

ChatScrollController threadScroll(WidgetTester tester) =>
    tester.widget<SingleChildScrollView>(thread).controller!
        as ChatScrollController;

void main() {
  testWidgets('a friend\'s message arrives live, with no pull down, and the '
      'chat is marked read again', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Door’s open, come on in.', central(11, 28, 11));
    await world.open(tester, id);
    expect(world.chat.listening, contains(id));
    final reads = world.chat.reads.length;
    final summaries = world.chat.summaryReads;

    world.say(id, riley, 'Leaving now.', central(11, 28, 12));
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(inChat(find.text('Leaving now.')), findsOneWidget);
    expect(world.chat.reads.length, greaterThan(reads));
    expect(world.chat.summaryReads, greaterThanOrEqualTo(summaries));
    // Arriving while the newest was in view, it is in view too.
    expect(inChat(find.text('Leaving now.')).hitTestable(), findsOneWidget);
  });

  testWidgets('a message deleted elsewhere, as on another of your phones, '
      'leaves the thread', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final gone = world.say(id, sam, 'Oops, wrong chat', central(11, 28, 11));
    world.say(id, riley, 'Ha', central(11, 28, 11, 1));
    await world.open(tester, id);
    expect(inChat(find.text('Oops, wrong chat')), findsOneWidget);

    await world.chat.delete(gone.id);
    await tester.pumpAndSettle();
    expect(inChat(find.text('Oops, wrong chat')), findsNothing);
    expect(inChat(find.text('Ha')), findsOneWidget);
  });

  testWidgets('closing the chat stops listening and marks it read once more', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'Hi', central(11, 28, 11));
    await world.open(tester, id);
    final reads = world.chat.reads.length;

    await tester.tap(
      inChat(find.bySemanticsLabel(strings.topBarBack('Friendsgiving'))),
    );
    await tester.pumpAndSettle();
    expect(world.chat.listening, isEmpty);
    expect(world.chat.reads.length, reads + 1);
  });

  testWidgets('reading further up, a new message comes in under the view, '
      'which keeps its place', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    for (var i = 0; i < 30; i++) {
      world.say(
        id,
        jordan,
        'Message $i',
        central(11, 28, 9 + i ~/ 10, i % 10 * 6),
      );
    }
    await world.open(tester, id);
    expect(threadScroll(tester).atNewest, isTrue);

    await tester.drag(thread, const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(threadScroll(tester).atNewest, isFalse);
    final shown = inChat(find.text('Message 20'));
    final before = tester.getTopLeft(shown).dy;

    world.say(id, riley, 'Something new', central(11, 28, 12));
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(shown).dy, before);
    expect(inChat(find.text('Something new')).hitTestable(), findsNothing);
  });

  testWidgets('a message sent on one phone shows on another, with no pull '
      'down', (tester) async {
    final phones = FriendPhones(clock: FakeClock(noonInCentral));
    final id = phones.events.addEvent(
      groupId: phones.groupId,
      creatorId: jordan.id,
      title: 'Friendsgiving',
      start: StartsAt(central(11, 28, 17)),
      dayZone: FakeTimeZone.central,
    );
    final sams = FriendPhone(testPeople[0], FakeTimeZone.central);
    final jordans = FriendPhone(jordan, FakeTimeZone.central);

    await phones.restart(tester, jordans);
    await openChat(tester, id);
    expect(inChat(find.text(strings.chatEmptyTitle)), findsOneWidget);

    await phones.restart(tester, sams);
    await openChat(tester, id);
    await type(tester, 'On my way. Need anything?');
    await tapSend(tester);
    expect(phones.chat.messagesIn(id), hasLength(1));

    await phones.show(tester, jordans);
    expect(inChat(find.text('On my way. Need anything?')), findsOneWidget);
    expect(
      inChat(find.text('Sam · 12 PM', findRichText: true)),
      findsOneWidget,
    );
    expect(inChat(find.text(strings.chatEmptyTitle)), findsNothing);
  });
}
