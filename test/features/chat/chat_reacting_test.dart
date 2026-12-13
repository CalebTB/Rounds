// Chat piece 1, Done when 2, 3 and 6: picking a reaction in the hold menu
// lands it on the bubble, a second pick swaps it, and picking yours takes
// it back; a double tap gives Like; offline the row is dimmed and nothing
// is sent. A reaction the server doesn't take goes back, with a toast.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reaction_row.dart';
import 'package:rounds/features/chat/chat_repository.dart';

import '../../support/app_harness.dart' show strings;
import 'chat_hold_kit.dart';

typedef _React = ({String messageId, ChatReaction? reaction});

void main() {
  testWidgets('picking a reaction lands it on the bubble, with a light '
      'haptic, and closes the menu', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);
    final phone = PhoneChannel(tester);

    await react(tester, friendsWords, ChatReaction.love);

    expect(holdMenu, findsNothing);
    expect(hold.world.chat.reacts, <_React>[
      (messageId: hold.friends.id, reaction: ChatReaction.love),
    ]);
    expect(badgeOf(friendsWords, ChatReaction.love), findsOneWidget);
    expect(phone.haptics, [
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.lightImpact',
    ]);
  });

  testWidgets('the hold row marks yours, a second pick swaps it, and '
      'picking yours takes it back', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);

    await react(tester, ownWords, ChatReaction.like);
    await holdOn(tester, ownWords);
    final like = tester.widget<Pressable>(reactionButton(ChatReaction.like));
    expect(like.selected, isTrue);
    expect(
      tester.widget<Pressable>(reactionButton(ChatReaction.wow)).selected,
      isFalse,
    );
    await tester.tap(reactionButton(ChatReaction.wow));
    await tester.pumpAndSettle();

    expect(badgeOf(ownWords, ChatReaction.like), findsNothing);
    expect(badgeOf(ownWords, ChatReaction.wow), findsOneWidget);

    await react(tester, ownWords, ChatReaction.wow);

    expect(badgesOf(ownWords), findsOneWidget);
    expect(badgeOf(ownWords, ChatReaction.wow), findsNothing);
    expect(hold.world.chat.reacts, <_React>[
      (messageId: hold.own.id, reaction: ChatReaction.like),
      (messageId: hold.own.id, reaction: ChatReaction.wow),
      (messageId: hold.own.id, reaction: null),
    ]);
  });

  testWidgets('a double tap gives Like; another keeps it', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);

    await doubleTap(tester, friendsWords);

    expect(holdMenu, findsNothing);
    expect(badgeOf(friendsWords, ChatReaction.like), findsOneWidget);
    expect(hold.world.chat.reacts, <_React>[
      (messageId: hold.friends.id, reaction: ChatReaction.like),
    ]);

    await doubleTap(tester, friendsWords);
    expect(badgeOf(friendsWords, ChatReaction.like), findsOneWidget);
    expect(hold.world.chat.reacts, hasLength(1));
  });

  testWidgets('a double tap swaps another reaction of yours for Like', (
    tester,
  ) async {
    final hold = HoldWorld();
    await hold.open(tester);
    await react(tester, friendsWords, ChatReaction.haha);

    await doubleTap(tester, friendsWords);

    expect(badgeOf(friendsWords, ChatReaction.haha), findsNothing);
    expect(badgeOf(friendsWords, ChatReaction.like), findsOneWidget);
  });

  testWidgets('offline the row is dimmed with its note and does nothing, '
      'and a double tap does nothing', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);
    hold.world.serverFollowsConnection();
    hold.world.online.online = false;
    await tester.pumpAndSettle();

    await holdOn(tester, friendsWords);
    expect(
      find.descendant(
        of: find.byType(ChatReactionRow),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Opacity &&
              widget.opacity == ChatReactionAmounts.offlineRowOpacity,
        ),
      ),
      findsOneWidget,
    );
    expect(find.text(strings.chatReactOffline), findsOneWidget);
    expect(
      tester.widget<Pressable>(reactionButton(ChatReaction.love)).onTap,
      isNull,
    );
    // The rest of the menu still works.
    expect(holdItem(strings.chatCopy), findsOneWidget);
    // A tap on the dimmed row falls through to the dimmed chat, which
    // closes the menu.
    await tester.tap(reactionButton(ChatReaction.love), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(holdMenu, findsNothing);

    await doubleTap(tester, friendsWords);

    expect(hold.world.chat.reacts, isEmpty);
    expect(badgesOf(friendsWords), findsOneWidget);
    expect(badgeOf(friendsWords, ChatReaction.like), findsNothing);
    expect(badgeOf(friendsWords, ChatReaction.love), findsNothing);
  });

  testWidgets('a reaction the server doesn\'t take goes back, says so, and '
      'Retry sends it again', (tester) async {
    final hold = HoldWorld();
    await hold.open(tester);
    hold.world.chat.reactFailure = const ChatFailure(ChatFailureKind.offline);

    await react(tester, friendsWords, ChatReaction.love);

    expect(badgeOf(friendsWords, ChatReaction.love), findsNothing);
    expect(find.text(strings.chatReactFailed), findsOneWidget);

    hold.world.chat.reactFailure = null;
    await tester.tap(find.text(strings.toastRetry));
    await tester.pumpAndSettle();
    expect(badgeOf(friendsWords, ChatReaction.love), findsOneWidget);
    expect(hold.world.chat.reacts.last, (
      messageId: hold.friends.id,
      reaction: ChatReaction.love,
    ));
  });
}
