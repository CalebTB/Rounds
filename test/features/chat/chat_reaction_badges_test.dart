// Chat piece 1, Builds 4 and 6: the reactions on a message sit under its
// bubble as badges in the order each was first given, each with its count from 2,
// "9+" past 9, yours tinted `lavender`; a friend's reaction heard live
// lands on its message in place (V2ChatReactions, Motion 39).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reaction_art.dart';

import '../../support/app_harness.dart' show strings;
import 'chat_hold_kit.dart';
import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

/// The badge's ground: `lavender` for yours, `surface` otherwise.
Color groundOf(WidgetTester tester, String words, ChatReaction reaction) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: badgeOf(words, reaction),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return (box.decoration as BoxDecoration).color!;
}

void main() {
  testWidgets('counts show from 2, past 9 as "9+", in the order given, '
      'yours tinted', (tester) async {
    final hold = HoldWorld();
    final chat = hold.world.chat;
    // Twelve gave Ha ha to Jordan's, Sam among them; one gave Love.
    chat.addReaction(hold.friends.id, sam.id, ChatReaction.haha);
    for (var i = 0; i < 11; i++) {
      chat.addReaction(hold.friends.id, 'friend-$i', ChatReaction.haha);
    }
    chat.addReaction(hold.friends.id, alex.id, ChatReaction.love);
    // Two gave Love to Sam's, and one Like.
    chat.addReaction(hold.own.id, jordan.id, ChatReaction.like);
    chat.addReaction(hold.own.id, alex.id, ChatReaction.love);
    chat.addReaction(hold.own.id, riley.id, ChatReaction.love);
    await hold.open(tester);

    expect(badgeCount(tester, friendsWords, ChatReaction.haha), '9+');
    expect(badgeCount(tester, friendsWords, ChatReaction.love), isNull);
    expect(badgeCount(tester, ownWords, ChatReaction.love), '2');
    expect(badgeCount(tester, ownWords, ChatReaction.like), isNull);

    final c = AppColors.light;
    expect(groundOf(tester, friendsWords, ChatReaction.haha), c.lavender);
    expect(groundOf(tester, friendsWords, ChatReaction.love), c.surface);
    expect(groundOf(tester, ownWords, ChatReaction.love), c.surface);

    // In the order each was first given: Ha ha, then Love, though Love
    // comes first in the hold row.
    final arts = tester
        .widgetList<ChatReactionArt>(
          find.descendant(
            of: badgesOf(friendsWords),
            matching: find.byType(ChatReactionArt),
          ),
        )
        .map((art) => art.reaction);
    expect(arts, [ChatReaction.haha, ChatReaction.love]);

    // A screen reader hears each with its count, and which is yours.
    expect(
      find.bySemanticsLabel(
        strings.chatReactionBadgeLabelYours(strings.chatReactionHaha, 12),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        strings.chatReactionBadgeLabel(strings.chatReactionLove, 2),
      ),
      findsOneWidget,
    );
  });

  testWidgets('yours sits under your own message at its end, a friend\'s '
      'at its start', (tester) async {
    final hold = HoldWorld();
    hold.world.chat
      ..addReaction(hold.friends.id, alex.id, ChatReaction.wow)
      ..addReaction(hold.own.id, alex.id, ChatReaction.wow);
    await hold.open(tester);

    final friendsBadge = tester.getRect(
      badgeOf(friendsWords, ChatReaction.wow),
    );
    final friendsBubble = tester.getRect(bubbleOf(friendsWords));
    expect(friendsBadge.left, lessThan(friendsBubble.center.dx));
    final ownBadge = tester.getRect(badgeOf(ownWords, ChatReaction.wow));
    final ownBubble = tester.getRect(bubbleOf(ownWords));
    expect(ownBadge.right, greaterThan(ownBubble.center.dx));
  });

  testWidgets('a friend\'s reaction heard live pops onto its message and '
      'its count rolls, the thread staying where it is', (tester) async {
    final hold = HoldWorld();
    hold.world.chat.addReaction(hold.own.id, alex.id, ChatReaction.love);
    await hold.open(tester);
    final before = threadPosition(tester).pixels;
    final reads = hold.world.chat.reactionReads;

    hold.world.chat.announceReaction(
      ChatReactionChange(
        messageId: hold.own.id,
        userId: riley.id,
        reaction: ChatReaction.love,
      ),
    );
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    // Mid-roll, the old count and the new.
    expect(
      find.descendant(
        of: badgeOf(ownWords, ChatReaction.love),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );
    await tester.pumpAndSettle();

    expect(badgeCount(tester, ownWords, ChatReaction.love), '2');
    expect(threadPosition(tester).pixels, before);
    expect(hold.world.chat.reactionReads, reads);

    hold.world.chat.announceReaction(
      ChatReactionChange(
        messageId: hold.friends.id,
        userId: riley.id,
        reaction: ChatReaction.question,
      ),
    );
    await tester.pump();
    await tester.pump();
    final pop = tester.widget<ScaleTransition>(
      find
          .ancestor(
            of: badgeOf(friendsWords, ChatReaction.question),
            matching: find.byType(ScaleTransition),
          )
          .first,
    );
    expect(pop.scale.value, lessThan(1));
    await tester.pumpAndSettle();
    expect(badgeOf(friendsWords, ChatReaction.question), findsOneWidget);
  });

  testWidgets('a reaction taken back shrinks away', (tester) async {
    final hold = HoldWorld();
    hold.world.chat.addReaction(hold.friends.id, alex.id, ChatReaction.love);
    await hold.open(tester);

    hold.world.chat.announceReaction(
      ChatReactionChange(messageId: hold.friends.id, userId: alex.id),
    );
    await tester.pump();
    await tester.pump(AppDurations.durationFast ~/ 2);
    expect(badgeOf(friendsWords, ChatReaction.love), findsOneWidget);
    await tester.pumpAndSettle();
    expect(badgeOf(friendsWords, ChatReaction.love), findsNothing);
  });
}
