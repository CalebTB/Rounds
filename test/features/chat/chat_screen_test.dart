// Event chat (MvpChat and its states, Sprint 9): the thread in order, its
// days, the New line, grey lines, a reported message's place, runs, names
// from the group; the empty, loading and error states; the bell; the
// notice and its countdown after the event (MvpChatAfter); and a
// cancelled event's chat, which reads but takes no messages.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_skeleton.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

/// MvpChat's thread for Friendsgiving: Jordan's grey line and message
/// yesterday; today Alex asks, Sam (on this phone) answers, the chat is
/// read, then Riley and Jordan write.
String mvpChat(ChatWorld world) {
  final id = world.friendsgiving();
  world.chat.addLine(
    id,
    ChatLineEdited(
      actorId: jordan.id,
      actorName: 'Jordan',
      time: true,
      place: false,
      start: StartsAt(central(11, 28, 17)),
    ),
    sentAt: central(11, 27, 18),
  );
  world.say(
    id,
    jordan,
    'Pushed it an hour so the turkey is done.',
    central(11, 27, 18, 5),
  );
  world.say(
    id,
    alex,
    'Can anyone give me a ride from the east side?',
    central(11, 28, 10, 52),
  );
  world.say(id, sam, 'I can. Pick you up at 4:30.', central(11, 28, 10, 58));
  world.chat.readAt[id] = central(11, 28, 11);
  world.say(
    id,
    riley,
    'Might be 15 minutes late. Save me a plate.',
    central(11, 28, 11, 31),
  );
  world.say(id, jordan, 'Always.', central(11, 28, 11, 45));
  return id;
}

/// Where [text] sits on the thread: larger is further down.
Future<double> topOf(WidgetTester tester, String text) =>
    threadTopOf(tester, inChat(find.text(text, findRichText: true)));

void main() {
  testWidgets('the thread reads oldest first, with its days, the grey line, '
      'names and times, and the New line after what was read', (tester) async {
    final world = ChatWorld(sam);
    final id = mvpChat(world);
    await world.open(tester, id);

    final order = [
      strings.inboxYesterday,
      'Jordan moved the time to Sat, Nov 28 at 5 PM',
      'Jordan · 6:05 PM',
      'Pushed it an hour so the turkey is done.',
      strings.chatToday,
      'Alex · 10:52 AM',
      'Can anyone give me a ride from the east side?',
      'I can. Pick you up at 4:30.',
      '10:58 AM',
      strings.chatNew,
      'Riley · 11:31 AM',
      'Might be 15 minutes late. Save me a plate.',
      'Jordan · 11:45 AM',
      'Always.',
    ];
    for (var i = 1; i < order.length; i++) {
      final above = await topOf(tester, order[i - 1]);
      expect(
        await topOf(tester, order[i]),
        greaterThan(above),
        reason: '"${order[i]}" comes under "${order[i - 1]}"',
      );
    }
    // Yours sit on the right, a friend's on the left.
    final mine = tester.getRect(
      inChat(find.text('I can. Pick you up at 4:30.')),
    );
    final alexs = tester.getRect(
      inChat(find.text('Can anyone give me a ride from the east side?')),
    );
    expect(mine.right, greaterThan(alexs.right));
    expect(alexs.left, lessThan(mine.left));
    // Opening marked it read, and the event page's card reads again.
    expect(world.chat.reads, contains(id));
    expect(find.bySemanticsLabel(strings.chatNewLabel), findsOneWidget);
    expect(inChat(find.text(strings.chatClearsAfter(7))), findsOneWidget);
  });

  testWidgets('a grey line with nothing to say is left out, and your own '
      'change reads "You"', (tester) async {
    final world = ChatWorld(jordan);
    final id = world.friendsgiving();
    world.chat.addLine(
      id,
      ChatLineEdited(
        actorId: jordan.id,
        actorName: 'Jordan',
        time: false,
        place: true,
        start: StartsAt(central(11, 28, 17)),
        placeName: 'Jordan’s place',
      ),
      sentAt: central(11, 28, 9),
    );
    world.chat.addText(
      id,
      authorId: sam.id,
      body: 'Nice',
      sentAt: central(11, 28, 9, 1),
    );
    // A system message this build can't read: no line at all.
    world.chat.addLine(
      id,
      const ChatLineCancelled(actorId: null, actorName: null),
      sentAt: central(11, 28, 9, 2),
    );
    await world.open(tester, id);
    expect(inChat(find.text('You moved it to Jordan’s place')), findsOneWidget);
    expect(
      inChat(find.text('Someone who left cancelled the event')),
      findsOneWidget,
    );
  });

  testWidgets('one person\'s messages in a row sit together: the name once, '
      'the face once, and a pause of more than five minutes starts again', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    world.say(id, jordan, 'First', central(11, 28, 9));
    world.say(id, jordan, 'Second', central(11, 28, 9, 2));
    world.say(id, jordan, 'Later', central(11, 28, 9, 30));
    world.say(id, sam, 'Mine one', central(11, 28, 9, 40));
    world.say(id, sam, 'Mine two', central(11, 28, 9, 41));
    await world.open(tester, id);

    expect(
      inChat(find.text('Jordan · 9 AM', findRichText: true)),
      findsOneWidget,
    );
    expect(
      inChat(find.text('Jordan · 9:02 AM', findRichText: true)),
      findsNothing,
    );
    expect(
      inChat(find.text('Jordan · 9:30 AM', findRichText: true)),
      findsOneWidget,
    );
    // Your time shows under the last of your run only.
    expect(inChat(find.text('9:40 AM')), findsNothing);
    expect(inChat(find.text('9:41 AM')), findsOneWidget);
    // Jordan's face beside "Second" and "Later", the last of each run.
    // Top to bottom: the thread builds its rows newest first.
    double top(Element element) =>
        (element.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;
    final faces =
        tester
            .elementList(
              inChat(
                find.ancestor(
                  of: find.byType(AppAvatar),
                  matching: find.byType(Visibility),
                ),
              ),
            )
            .toList()
          ..sort((a, b) => top(a).compareTo(top(b)));
    final shown = [
      for (final face in faces) (face.widget as Visibility).visible,
    ];
    expect(shown, [false, true, true]);
  });

  testWidgets('a message you reported reads "You reported this message" in '
      'its place; one from someone who left is named so', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final rude = world.say(id, jordan, 'Something rude', central(11, 28, 9));
    world.chat.addText(
      id,
      authorId: 'left-person',
      body: 'anyone doing green beans?',
      sentAt: central(11, 28, 9, 30),
    );
    world.chat.reported.add(rude.id);
    await world.open(tester, id);

    expect(inChat(find.text('Something rude')), findsNothing);
    expect(inChat(find.text(strings.chatReportedMessage)), findsOneWidget);
    expect(
      inChat(find.text('Someone who left · 9:30 AM', findRichText: true)),
      findsOneWidget,
    );
  });

  testWidgets('no messages yet: the empty state names the group', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    await world.open(tester, id);
    expect(inChat(find.text(strings.chatEmptyTitle)), findsOneWidget);
    expect(
      inChat(find.text(strings.chatEmptyMessage('The Usuals'))),
      findsOneWidget,
    );
    expect(inChat(find.byType(EditableText)), findsOneWidget);
  });

  testWidgets('the first load shows the skeleton, then the thread', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = mvpChat(world);
    final hold = world.chat.hold = Completer<void>();
    await world.pump(tester);
    await openChat(tester, id, settle: false);
    await tester.pump(LoadingTiming.quietFor);
    await tester.pump(AppDurations.durationSlow);
    expect(inChat(find.byType(ChatSkeleton)), findsOneWidget);
    world.chat.hold = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(inChat(find.byType(ChatSkeleton)), findsNothing);
    expect(inChat(find.text('Always.')), findsOneWidget);
  });

  testWidgets('a failed load says so, and Try again reads it', (tester) async {
    final world = ChatWorld(sam);
    final id = mvpChat(world);
    world.chat.messagesFailure = const ChatFailure(ChatFailureKind.offline);
    await world.open(tester, id);
    expect(inChat(find.text(strings.chatLoadFailedTitle)), findsOneWidget);
    expect(inChat(find.byType(EditableText)), findsNothing);

    world.chat.messagesFailure = null;
    await tester.tap(inChat(find.text(strings.errorStateTryAgain)));
    await tester.pumpAndSettle();
    expect(inChat(find.text(strings.chatLoadFailedTitle)), findsNothing);
    expect(inChat(find.text('Always.')), findsOneWidget);
  });

  testWidgets('the bell mutes with the Muted pill, and unmutes', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = mvpChat(world);
    await world.open(tester, id);
    expect(inChat(find.text(strings.chatMuted)), findsNothing);

    await tester.tap(inChat(find.bySemanticsLabel(strings.chatMute)));
    await tester.pumpAndSettle();
    expect(world.chat.mutes.last, (eventId: id, muted: true));
    expect(inChat(find.text(strings.chatMuted)), findsOneWidget);
    expect(inChat(find.bySemanticsLabel(strings.chatUnmute)), findsOneWidget);

    await tester.tap(inChat(find.bySemanticsLabel(strings.chatUnmute)));
    await tester.pumpAndSettle();
    expect(world.chat.mutes.last, (eventId: id, muted: false));
    expect(inChat(find.text(strings.chatMuted)), findsNothing);
  });

  testWidgets('a muted chat opens muted; a mute that fails says so and the '
      'bell is as it was', (tester) async {
    final world = ChatWorld(sam);
    final id = mvpChat(world);
    world.chat.muted.add(id);
    world.chat.muteFailure = const ChatFailure(ChatFailureKind.offline);
    await world.open(tester, id);
    expect(inChat(find.text(strings.chatMuted)), findsOneWidget);

    await tester.tap(inChat(find.bySemanticsLabel(strings.chatUnmute)));
    await tester.pumpAndSettle();
    expect(inChat(find.text(strings.chatUnmuteFailed)), findsOneWidget);
    expect(inChat(find.text(strings.chatMuted)), findsOneWidget);
  });

  testWidgets('after the event the notice counts down to the clear', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = mvpChat(world);
    // Friendsgiving ended at midnight on Nov 29; it clears 7 days on, at
    // the start of Dec 6, so Dec 5 is its last day.
    world.clock.current = central(11, 30, 12);
    await world.open(tester, id);
    expect(inChat(find.text('Chat clears in 5 days')), findsOneWidget);
    final pill = tester.widget<DecoratedBox>(
      find
          .ancestor(
            of: inChat(find.text('Chat clears in 5 days')),
            matching: find.byType(DecoratedBox),
          )
          .first,
    );
    expect((pill.decoration as BoxDecoration).color, AppColors.light.sunnyTint);
  });

  testWidgets('a cancelled event\'s chat reads, with no message box', (
    tester,
  ) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving(cancelled: true);
    world.chat.addLine(
      id,
      ChatLineCancelled(actorId: jordan.id, actorName: 'Jordan'),
      sentAt: central(11, 28, 9),
    );
    await world.open(tester, id);
    expect(inChat(find.text('Jordan cancelled the event')), findsOneWidget);
    expect(inChat(find.byType(EditableText)), findsNothing);
    expect(inChat(find.bySemanticsLabel(strings.chatSend)), findsNothing);
  });

  testWidgets('a send refused as cancelled says so, drops the message and '
      'leaves the chat read-only', (tester) async {
    final world = ChatWorld(sam);
    final id = mvpChat(world);
    await world.open(tester, id);
    world.chat.sendFailure = const ChatFailure(ChatFailureKind.cancelled);
    await world.events.cancelAs(id, jordan.id);

    await type(tester, 'See you there');
    await tapSend(tester);
    expect(inChat(find.text(strings.chatSendCancelled)), findsOneWidget);
    expect(inChat(find.text('See you there')), findsNothing);
    expect(world.outbox.entries, isEmpty);
    expect(inChat(find.byType(EditableText)), findsNothing);
  });
}
