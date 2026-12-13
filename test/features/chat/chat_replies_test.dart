// Chat piece 1 · Replies (Done when 8): a swipe right or Reply starts a
// reply, the sent reply carries its quote, and a deleted or hidden
// original reads as its board.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reply_bar.dart';
import 'package:rounds/features/chat/chat_reply_quote.dart';

import '../../support/app_harness.dart';
import 'chat_hold_kit.dart';
import 'chat_replies_kit.dart';
import 'chat_test_kit.dart';

void main() {
  group('a swipe right', () {
    testWidgets('past the line starts a reply, with a light haptic, and the '
        'keyboard comes up', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      world.say(id, casey, beans, central(11, 28, 11, 40));
      await world.open(tester, id);
      final at = tester.getTopLeft(inChat(find.text(beans))).dx;
      final haptics = recordHaptics(tester);

      await swipe(tester, beans, pastLine);

      expect(haptics, ['HapticFeedbackType.lightImpact']);
      expect(replyBar, findsOneWidget);
      expect(inChat(find.text(strings.chatReplyingTo('Casey'))), findsOne);
      expect(inChat(find.text(beans)), findsNWidgets(2));
      expect(boxHasFocus(tester), isTrue);
      // The message sprang back into its place.
      expect(tester.getTopLeft(inChat(find.text(beans)).first).dx, at);
    });

    testWidgets('before the line does nothing, and springs back', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      world.say(id, casey, beans, central(11, 28, 11, 40));
      await world.open(tester, id);
      final at = tester.getTopLeft(inChat(find.text(beans))).dx;
      final haptics = recordHaptics(tester);

      await swipe(tester, beans, shortOfLine);

      expect(haptics, isEmpty);
      expect(replyBar, findsNothing);
      expect(tester.getTopLeft(inChat(find.text(beans))).dx, at);
    });

    testWidgets('works on your own message', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      world.say(id, sam, own, central(11, 28, 11, 40));
      await world.open(tester, id);

      await swipe(tester, own, pastLine);

      expect(inChat(find.text(strings.chatReplyingToYourself)), findsOne);
    });

    testWidgets('on a grey line, or a message still waiting, does nothing', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      world.online.online = false;
      final id = world.friendsgiving();
      world.chat.addLine(
        id,
        ChatLineCancelled(actorId: jordan.id, actorName: 'Jordan'),
        sentAt: central(11, 28, 11),
      );
      await world.open(tester, id);
      await type(tester, 'On my way');
      await tapSend(tester);
      expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);

      await swipe(tester, 'On my way', pastLine);
      expect(replyBar, findsNothing);
      await tester.drag(
        inChat(find.textContaining('Jordan cancelled')),
        const Offset(pastLine, 0),
      );
      await tester.pumpAndSettle();
      expect(replyBar, findsNothing);
    });

    testWidgets('still lets a hold open the menu and a double tap give Like', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      world.say(id, casey, beans, central(11, 28, 11, 40));
      await world.open(tester, id);

      await holdOn(tester, beans);
      expect(holdMenu, findsOneWidget);
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();
      await doubleTap(tester, beans);
      expect(world.chat.reacts, hasLength(1));
    });
  });

  group('the reply bar', () {
    testWidgets('opens from Reply in the hold menu, and its X takes the reply '
        'away but keeps the draft', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      world.say(id, casey, beans, central(11, 28, 11, 40));
      await world.open(tester, id);

      await holdOn(tester, beans);
      await tester.tap(holdItem(strings.chatReply));
      await tester.pumpAndSettle();
      expect(inChat(find.text(strings.chatReplyingTo('Casey'))), findsOne);
      expect(boxHasFocus(tester), isTrue);

      await type(tester, 'I’ll bring them');
      await tester.tap(inChat(find.bySemanticsLabel(strings.chatStopReplying)));
      await tester.pumpAndSettle();
      expect(replyBar, findsNothing);
      expect(draft(tester), 'I’ll bring them');

      await tapSend(tester);
      expect(world.chat.sends.single.replyToId, isNull);
    });

    testWidgets('names one line of a long original', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      world.say(id, alex, 'Can anyone drive?\nI can chip in.', noonInCentral);
      await world.open(tester, id);

      await swipe(tester, 'Can anyone drive?\nI can chip in.', pastLine);

      final bar = tester.widget<ChatReplyBar>(replyBar);
      expect(bar.target.firstLine, 'Can anyone drive?');
    });
  });

  testWidgets('a reply sent with the bar answers its message, and shows its '
      'quote', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final asked = world.say(id, casey, beans, central(11, 28, 11, 40));
    await world.open(tester, id);

    await swipe(tester, beans, pastLine);
    await type(tester, 'I’ll bring them!');
    await tapSend(tester);

    expect(world.chat.sends.single.replyToId, asked.id);
    expect(replyBar, findsNothing);
    final quote = quoteIn('I’ll bring them!');
    expect(quote, findsOneWidget);
    expect(find.descendant(of: quote, matching: find.text('Casey')), findsOne);
    expect(find.descendant(of: quote, matching: find.text(beans)), findsOne);
  });

  group('a quote', () {
    testWidgets('of your own message names you', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      final mine = world.say(id, sam, own, central(11, 28, 10, 58));
      world.chat.addText(
        id,
        authorId: alex.id,
        body: 'Thank you.',
        sentAt: central(11, 28, 11),
        replyToId: mine.id,
      );
      await world.open(tester, id);

      final quote = quoteIn('Thank you.');
      expect(
        find.descendant(of: quote, matching: find.text(strings.chatYou)),
        findsOne,
      );
    });

    testWidgets('of a deleted message reads "Message deleted", and a tap does '
        'nothing', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      world.chat.addMessage(
        ChatMessage(
          id: 'reply',
          room: ChatRoom.event(id),
          authorId: sam.id,
          kind: ChatMessageKind.text,
          body: 'Ha, no worries.',
          clientId: 'client-reply',
          sentAt: noonInCentral.toUtc(),
          quotedId: 'gone',
        ),
      );
      await world.open(tester, id);

      final quote = quoteIn('Ha, no worries.');
      expect(
        find.descendant(
          of: quote,
          matching: find.text(strings.chatQuoteDeleted),
        ),
        findsOne,
      );
      await tester.tap(quote);
      await tester.pumpAndSettle();
      expect(backPill, findsNothing);
      expect(world.chat.messageLookups, isEmpty);
    });

    testWidgets('of a message you reported reads "Message hidden" under its '
        'sender', (tester) async {
      final world = ChatWorld(sam);
      final id = world.friendsgiving();
      final reported = world.say(id, alex, 'Rude', central(11, 28, 11));
      world.chat.reported.add(reported.id);
      world.chat.addText(
        id,
        authorId: jordan.id,
        body: 'Not cool',
        sentAt: central(11, 28, 11, 1),
        replyToId: reported.id,
      );
      await world.open(tester, id);

      final quote = quoteIn('Not cool');
      expect(
        find.descendant(
          of: quote,
          matching: find.text(strings.chatQuoteHidden),
        ),
        findsOne,
      );
      expect(find.descendant(of: quote, matching: find.text('Alex')), findsOne);
    });
  });

  testWidgets('a waiting reply whose original is deleted before it goes is '
      'sent without the reply', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving();
    final asked = world.say(id, casey, beans, central(11, 28, 11, 40));
    await world.open(tester, id);
    world.online.online = false;
    await tester.pump();
    await swipe(tester, beans, pastLine);
    await type(tester, 'I’ll bring them!');
    await tapSend(tester);
    expect(inChat(find.text(strings.chatWaiting)), findsOneWidget);

    world.chat.deleted.add(asked.id);
    world.online.online = true;
    await tester.pumpAndSettle();

    expect(world.chat.sends.map((send) => send.replyToId), [asked.id, null]);
    expect(inChat(find.text(strings.chatWaiting)), findsNothing);
    expect(inChat(find.text(strings.chatNotSent)), findsNothing);
    final sent = world.chat.messagesIn(id).last;
    expect((sent.body, sent.isReply), ('I’ll bring them!', false));
  });

  testWidgets('holds at the largest text on a small phone, with a long '
      'original', (tester) async {
    final world = ChatWorld(sam);
    final id = world.friendsgiving(title: 'Friendsgiving at the lake house');
    final asked = world.say(
      id,
      alex,
      'Can anyone give me a ride from the east side? I can chip in for gas '
      'and I’ll be ready by 4.',
      central(11, 28, 11),
    );
    world.chat.addText(
      id,
      authorId: sam.id,
      body: 'Yes',
      sentAt: central(11, 28, 11, 1),
      replyToId: asked.id,
    );
    await world.open(
      tester,
      id,
      phone: smallestPhone,
      textScale: largestTextScale,
    );
    // The thread has little room here: the reply is brought into view.
    await tester.ensureVisible(inChat(find.text('Yes')));
    await tester.pumpAndSettle();
    await swipe(tester, 'Yes', pastLine);
    expect(tester.takeException(), isNull);
    expect(replyBar, findsOneWidget);
    expect(find.byType(ChatReplyQuote), findsWidgets);
  });
}
