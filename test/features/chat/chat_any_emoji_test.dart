// limits-1 Part B, any emoji with Rounds+ (Builds 3, Decided 10 and 11).
//
// Done when 4: a group without Rounds+ sees the six and nothing else: no
// seventh spot, and no word about Rounds+.
// Done when 5: when the group gets Rounds+ the seventh spot shows without
// closing the app, and goes when it ends.
// And how the spot works: it opens the phone's emoji keyboard, one emoji
// lands as your reaction, a letter sends nothing and says so, the six
// still work, and your own emoji sits lit in the spot until you take it
// back, with or without Rounds+.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_reaction_art.dart';
import 'package:rounds/features/chat/chat_hold_actions.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reacting.dart';
import 'package:rounds/features/chat/chat_reaction_row.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart' show strings;
import '../../support/fake_emoji_keyboard.dart';
import '../../support/fake_group_limits_repository.dart';
import 'chat_any_emoji_kit.dart';
import 'chat_hold_kit.dart';
import 'chat_test_kit.dart';
import 'crew_chat_kit.dart';

void main() {
  group('Done when 4: a group without Rounds+', () {
    testWidgets('sees the six and nothing else: no seventh spot, and no '
        'word about Rounds+', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard, plus: false);
      await hold.open(tester);

      await holdOn(tester, friendsWords);

      for (final reaction in ChatReaction.values) {
        expect(reactionButton(reaction), findsOneWidget);
      }
      expect(emojiSpot, findsNothing);
      expect(find.bySemanticsLabel(strings.chatReactMoreLabel), findsNothing);
      expect(
        find.descendant(of: holdMenu, matching: find.textContaining('Rounds+')),
        findsNothing,
      );
      expect(
        find.descendant(of: holdMenu, matching: find.textContaining('emoji')),
        findsNothing,
      );
      expect(keyboard.opens, 0);
    });

    testWidgets('a one-off\'s chat has the six, whatever groups its people '
        'are in', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final world = ChatWorld(sam)..groupLimits.limits = fakePlusGroupLimits;
      useKeyboard(world, keyboard);
      final id = world.events.addEvent(
        id: 'one-off',
        groupId: null,
        creatorId: sam.id,
        title: 'Coffee',
        start: StartsAt(central(11, 28, 17)),
        dayZone: zone,
      );
      world.say(id, sam, ownWords, central(11, 28, 11, 45));
      await world.open(tester, id);

      await holdOn(tester, ownWords);

      expect(reactionButton(ChatReaction.like), findsOneWidget);
      expect(emojiSpot, findsNothing);
    });
  });

  group('with Rounds+', () {
    testWidgets('a seventh spot ends the row, in an event\'s chat and the '
        'crew chat', (tester) async {
      final hold = emojiWorld(FakeEmojiKeyboard());
      await hold.open(tester);

      await holdOn(tester, friendsWords);

      expect(emojiSpot, findsOneWidget);
      expect(spotIsOpen(tester), isFalse);
      expect(find.bySemanticsLabel(strings.chatReactMoreLabel), findsOneWidget);
      // After the six, and the actions are still there.
      expect(
        tester.getTopLeft(emojiSpot).dx,
        greaterThan(
          tester.getTopRight(reactionButton(ChatReaction.question)).dx,
        ),
      );
      expect(holdItem(strings.chatReply), findsOneWidget);
    });

    testWidgets('the crew chat has it too', (tester) async {
      final world = ChatWorld(sam)..groupLimits.limits = fakePlusGroupLimits;
      useKeyboard(world, FakeEmojiKeyboard());
      world.sayInCrew(jordan, friendsWords, central(11, 28, 11, 40));
      await world.openCrewChat(tester);

      await holdOn(tester, friendsWords);

      expect(emojiSpot, findsOneWidget);
    });

    testWidgets('an event\'s chat goes by its event\'s own group, not the '
        'one selected', (tester) async {
      for (final eventsGroupHasPlus in [true, false]) {
        final world = ChatWorld(sam);
        useKeyboard(world, FakeEmojiKeyboard());
        // The Usuals are selected; the event is another group's.
        final other = world.crew.addGroup(
          name: 'Book club',
          members: [sam.id, jordan.id],
        );
        world.groupLimits.byGroup[eventsGroupHasPlus ? other : world.groupId] =
            fakePlusGroupLimits;
        final theirs = world.events.addEvent(
          id: 'book-night',
          groupId: other,
          creatorId: jordan.id,
          title: 'Book night',
          start: StartsAt(central(11, 28, 17)),
          dayZone: zone,
        );
        world.say(theirs, jordan, friendsWords, central(11, 28, 11, 40));

        await world.open(tester, theirs);
        await holdOn(tester, friendsWords);

        expect(
          emojiSpot,
          eventsGroupHasPlus ? findsOneWidget : findsNothing,
          reason: 'the event\'s group has Rounds+: $eventsGroupHasPlus',
        );
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  });

  group('Done when 5: Rounds+ starting and ending', () {
    testWidgets('the seventh spot shows when the group gets Rounds+ and '
        'goes when it ends, with the menu open', (tester) async {
      final hold = emojiWorld(FakeEmojiKeyboard(), plus: false);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      expect(emojiSpot, findsNothing);

      hold.world.groupLimits.change(hold.world.groupId, fakePlusGroupLimits);
      await tester.pumpAndSettle();
      expect(holdMenu, findsOneWidget);
      expect(emojiSpot, findsOneWidget);

      hold.world.groupLimits.change(hold.world.groupId, fakeFreeGroupLimits);
      await tester.pumpAndSettle();
      expect(holdMenu, findsOneWidget);
      expect(emojiSpot, findsNothing);
      for (final reaction in ChatReaction.values) {
        expect(reactionButton(reaction), findsOneWidget);
      }
    });

    testWidgets('Rounds+ ending with the keyboard open puts it away and '
        'brings the actions back', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();
      expect(keyboard.isOpen, isTrue);

      hold.world.groupLimits.change(hold.world.groupId, fakeFreeGroupLimits);
      await tester.pumpAndSettle();

      expect(emojiSpot, findsNothing);
      expect(keyboard.isOpen, isFalse);
      await tester.tap(holdItem(strings.chatReply));
      await tester.pumpAndSettle();
      expect(holdMenu, findsNothing);
      // An emoji that was already on its way sends nothing.
      keyboard.type('🥧');
      await tester.pumpAndSettle();
      expect(hold.world.chat.reacts, isEmpty);
    });

    testWidgets('an emoji the server refuses, Rounds+ having ended, goes '
        'back and says nothing; the spot is gone the next time', (
      tester,
    ) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();
      // It ended on the server, and the phone hasn't heard.
      hold.world.groupLimits
        ..joins = false
        ..limits = fakeFreeGroupLimits;
      hold.world.chat.reactFailure = const ChatPlusOnly();
      final readsBefore = hold.world.groupLimits.reads.length;

      keyboard.type('🥧');
      await tester.pumpAndSettle();

      expect(hold.world.chat.reacts.single.reaction, pie);
      expect(badgeOf(friendsWords, pie), findsNothing);
      expect(find.text(strings.chatReactFailed), findsNothing);
      expect(hold.world.groupLimits.reads.length, greaterThan(readsBefore));

      await holdOn(tester, friendsWords);
      expect(emojiSpot, findsNothing);
    });
  });

  group('picking an emoji', () {
    testWidgets('the spot opens the phone\'s emoji keyboard: the actions '
        'go, the spot waits, and nothing is written under the message', (
      tester,
    ) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      await holdOn(tester, friendsWords);

      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();

      expect(keyboard.opens, 1);
      expect(spotIsOpen(tester), isTrue);
      expect(find.bySemanticsLabel(strings.chatEmojiPickLabel), findsOneWidget);
      expect(find.text(strings.chatEmojiLetterHint), findsNothing);
      // The actions have faded away, out of reach.
      expect(
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(
                    of: find.byType(ChatHoldActions),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
        0,
      );
      await tester.tap(holdItem(strings.chatReply), warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(holdMenu, findsNothing, reason: 'a tap outside closes it');
      expect(keyboard.isOpen, isFalse);
      expect(hold.world.chat.reacts, isEmpty);
    });

    testWidgets('one emoji lands as your reaction, sent as the keyboard '
        'gave it, and the keyboard goes', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();

      keyboard.type('🥧');
      await tester.pumpAndSettle();

      expect(holdMenu, findsNothing);
      expect(keyboard.isOpen, isFalse);
      expect(hold.world.chat.reacts.single, (
        messageId: hold.friends.id,
        reaction: pie,
      ));
      expect(hold.world.chat.reacts.single.reaction!.wireName, '🥧');
      expect(badgeOf(friendsWords, pie), findsOneWidget);
    });

    testWidgets('a letter sends nothing and says so; an emoji after it '
        'still lands', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();

      for (final typed in ['a', 'ok', '1', ' ', '\n', '🥧🥧']) {
        keyboard.type(typed);
        await tester.pumpAndSettle();
      }

      expect(holdMenu, findsOneWidget);
      expect(hold.world.chat.reacts, isEmpty);
      expect(find.text(strings.chatEmojiLetterHint), findsOneWidget);
      expect(spotIsOpen(tester), isTrue);
      // Under the lifted message.
      final lifted = find.descendant(
        of: holdMenu,
        matching: find.text(friendsWords),
      );
      expect(
        tester.getTopLeft(find.text(strings.chatEmojiLetterHint)).dy,
        greaterThan(tester.getBottomLeft(lifted).dy),
      );

      keyboard.type('🥧');
      await tester.pumpAndSettle();
      expect(hold.world.chat.reacts.single.reaction, pie);
      expect(badgeOf(friendsWords, pie), findsOneWidget);
    });

    testWidgets('the six still work with the keyboard open', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();

      await tester.tap(reactionButton(ChatReaction.love));
      await tester.pumpAndSettle();

      expect(holdMenu, findsNothing);
      expect(keyboard.isOpen, isFalse);
      expect(hold.world.chat.reacts.single.reaction, ChatReaction.love);
      // The keyboard gives nothing more once the menu is gone.
      keyboard.type('🥧');
      await tester.pumpAndSettle();
      expect(hold.world.chat.reacts, hasLength(1));
    });

    testWidgets('a new emoji replaces the reaction you had: one each', (
      tester,
    ) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      hold.world.chat.addReaction(hold.friends.id, sam.id, ChatReaction.like);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();

      keyboard.type('🎉');
      await tester.pumpAndSettle();

      expect(badgeOf(friendsWords, ChatReaction.like), findsNothing);
      expect(badgeOf(friendsWords, const EmojiReaction('🎉')), findsOneWidget);
      expect(hold.world.chat.reactionsOn(hold.friends.id).byPerson, {
        sam.id: const EmojiReaction('🎉'),
      });
    });

    testWidgets('offline the seventh spot is dimmed with the row and opens '
        'nothing', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      hold.world.online.online = false;
      await tester.pumpAndSettle();
      await holdOn(tester, friendsWords);

      expect(emojiSpot, findsOneWidget);
      await tester.tap(emojiSpot, warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(keyboard.opens, 0);
    });

    testWidgets('an emoji is still given when the row that asked has left '
        'the thread, as when the list moves while the emoji flies', (
      tester,
    ) async {
      final hold = emojiWorld(FakeEmojiKeyboard());
      await hold.open(tester);
      final reacting = ChatReacting.of(
        tester.element(bubbleOf(friendsWords)),
        ChatRoom.event(hold.id),
      );

      final giving = reacting.give(null, hold.friends, pie);
      await tester.pumpAndSettle();
      await giving;

      expect(hold.world.chat.reacts.single.reaction, pie);
      expect(badgeOf(friendsWords, pie), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('the connection going with the keyboard open puts it away, '
        'says why, and an emoji already on its way sends nothing', (
      tester,
    ) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      await hold.open(tester);
      await holdOn(tester, friendsWords);
      await tester.tap(emojiSpot);
      await tester.pumpAndSettle();
      expect(keyboard.isOpen, isTrue);

      hold.world.online.online = false;
      await tester.pumpAndSettle();

      expect(keyboard.isOpen, isFalse);
      expect(spotIsOpen(tester), isFalse);
      expect(find.text(strings.chatReactOffline), findsOneWidget);
      expect(holdItem(strings.chatReply), findsOneWidget);
      keyboard.type('🥧');
      await tester.pumpAndSettle();
      expect(hold.world.chat.reacts, isEmpty);
      expect(holdMenu, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('your own emoji', () {
    testWidgets('sits lit in the seventh spot, and tapping it takes it '
        'back', (tester) async {
      final keyboard = FakeEmojiKeyboard();
      final hold = emojiWorld(keyboard);
      hold.world.chat.addReaction(hold.friends.id, sam.id, pie);
      await hold.open(tester);

      await holdOn(tester, friendsWords);

      expect(emojiSpot, findsNothing);
      expect(emojiInRow, findsOneWidget);
      expect(reactionButton(pie), findsOneWidget);
      expect(
        tester.getSemantics(reactionButton(pie)),
        isSemantics(label: '🥧', isSelected: true, isButton: true),
      );
      expect(holdItem(strings.chatReply), findsOneWidget);

      await tester.tap(reactionButton(pie));
      await tester.pumpAndSettle();

      expect(holdMenu, findsNothing);
      expect(keyboard.opens, 0);
      expect(hold.world.chat.reacts.single, (
        messageId: hold.friends.id,
        reaction: null,
      ));
      expect(badgeOf(friendsWords, pie), findsNothing);
      // With Rounds+ the spot is the way to any emoji again.
      await holdOn(tester, friendsWords);
      expect(emojiSpot, findsOneWidget);
    });

    testWidgets('after Rounds+ ends it stays, lit in the hold menu, and can '
        'be swapped for one of the six or taken back; then the spot is '
        'gone', (tester) async {
      final hold = emojiWorld(FakeEmojiKeyboard(), plus: false);
      hold.world.chat
        ..addReaction(hold.friends.id, sam.id, pie)
        ..addReaction(hold.own.id, sam.id, const EmojiReaction('🎉'));
      await hold.open(tester);
      expect(badgeOf(friendsWords, pie), findsOneWidget);

      await holdOn(tester, friendsWords);
      expect(reactionButton(pie), findsOneWidget);
      await tester.tap(reactionButton(ChatReaction.haha));
      await tester.pumpAndSettle();
      expect(badgeOf(friendsWords, pie), findsNothing);
      expect(badgeOf(friendsWords, ChatReaction.haha), findsOneWidget);
      await holdOn(tester, friendsWords);
      expect(emojiInRow, findsNothing);
      expect(emojiSpot, findsNothing);
      await tester.tapAt(const Offset(1, 1));
      await tester.pumpAndSettle();

      await holdOn(tester, ownWords);
      await tester.tap(reactionButton(const EmojiReaction('🎉')));
      await tester.pumpAndSettle();
      expect(badgeOf(ownWords, const EmojiReaction('🎉')), findsNothing);
      await holdOn(tester, ownWords);
      expect(
        tester.widget<ChatReactionRow>(find.byType(ChatReactionRow)).mine,
        isNull,
      );
      expect(emojiInRow, findsNothing);
      expect(emojiSpot, findsNothing);
    });
  });

  group('emoji from friends', () {
    testWidgets('show as badges after the six, and a heart with and '
        'without its colour mark count as one', (tester) async {
      final hold = emojiWorld(FakeEmojiKeyboard(), plus: false);
      hold.world.chat
        ..addReaction(hold.friends.id, riley.id, const EmojiReaction('❤️'))
        ..addReaction(
          hold.friends.id,
          testPeople[4].id,
          const EmojiReaction('❤'),
        )
        ..addReaction(hold.friends.id, alex.id, ChatReaction.like);
      await hold.open(tester);

      const heart = EmojiReaction('❤');
      expect(badgeOf(friendsWords, heart), findsOneWidget);
      expect(badgeCount(tester, friendsWords, heart), '2');
      expect(badgeOf(friendsWords, ChatReaction.like), findsOneWidget);
    });

    testWidgets('one heard live pops on, and Who reacted lists it with its '
        'emoji', (tester) async {
      final hold = emojiWorld(FakeEmojiKeyboard(), plus: false);
      await hold.open(tester);

      hold.world.chat.announceReaction(
        ChatReactionChange(
          messageId: hold.friends.id,
          userId: riley.id,
          reaction: pie,
        ),
      );
      await tester.pumpAndSettle();
      expect(badgeOf(friendsWords, pie), findsOneWidget);

      await tester.tap(badgeOf(friendsWords, pie));
      await tester.pumpAndSettle();
      expect(find.text(strings.chatWhoReactedTitle), findsOneWidget);
      expect(find.text(riley.firstName), findsWidgets);
      final row = find.ancestor(
        of: find.text(riley.firstName),
        matching: find.byType(AppListRow),
      );
      expect(
        find.descendant(of: row, matching: find.byType(ChatEmojiArt)),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.bySemanticsLabel('🥧')),
        findsOneWidget,
      );
    });
  });
}
