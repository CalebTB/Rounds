// Chat piece 1, Done when 14: the hold menu, the badges and Who reacted
// hold on the smallest and the largest phone, 320 and 430 points wide, at
// 1x, 2x and 3.1x text: every reaction and action whole and tappable, no
// line cut short and no word broken.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/widgets/sheet/app_sheet_panel.dart';
import 'package:rounds/features/chat/chat_friend_message.dart';
import 'package:rounds/features/chat/chat_hold_actions.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_own_message.dart';

import '../../support/app_harness.dart'
    show largestPhone, phoneTextScales, smallestPhone, strings;
import '../../support/real_font.dart';
import '../../support/reachable.dart';
import 'chat_hold_kit.dart';
import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';

void main() {
  setUpAll(loadRoboto);

  for (final phone in [smallestPhone, largestPhone]) {
    for (final scale in phoneTextScales) {
      final where = 'on the ${phone.name} at ${scale}x text';

      testWidgets('the hold menu on a long message, a friend\'s and your '
          'own: nothing is clipped $where', (tester) async {
        final hold = HoldWorld(friendsBody: longWords, ownBody: longWords);
        await hold.open(tester, phone: phone, textScale: scale);
        for (final own in [false, true]) {
          final bubble = inChat(
            find.descendant(
              of: find.byType(own ? ChatOwnMessage : ChatFriendMessage),
              matching: find.text(longWords),
            ),
          );
          await buildInThread(tester, bubble);
          await tester.ensureVisible(bubble);
          await tester.pumpAndSettle();
          // A long message at the largest text is taller than the thread:
          // hold it where it shows.
          final shows = tester
              .getRect(bubble)
              .intersect(tester.getRect(chatThread));
          await tester.longPressAt(shows.center);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          for (final reaction in ChatReaction.values) {
            await expectReachable(
              tester,
              reactionButton(reaction),
              whole: true,
            );
          }
          for (final label in [
            strings.chatReply,
            strings.chatCopy,
            // The plan group (Chat piece 4); this chat's bring list is off,
            // and an event's chat starts no new plan (Caleb, Dec 15).
            if (own) strings.chatPlanSplit,
            own ? strings.chatDelete : strings.chatReport,
          ]) {
            await expectReachable(tester, holdItem(label), whole: true);
          }
          expectNoBrokenWords(tester, within: find.byType(ChatHoldActions));

          await tester.tapAt(const Offset(1, 1));
          await tester.pumpAndSettle();
          expect(holdMenu, findsNothing);
        }
      });

      testWidgets('badges and Who reacted: nothing is clipped $where', (
        tester,
      ) async {
        final hold = HoldWorld();
        // The crew's seven, each with one of the six.
        for (final (index, person) in testPeople.indexed) {
          hold.world.chat.addReaction(
            hold.friends.id,
            person.id,
            ChatReaction.values[index % ChatReaction.values.length],
          );
        }
        await hold.open(tester, phone: phone, textScale: scale);
        expect(tester.takeException(), isNull);
        await buildInThread(tester, bubbleOf(friendsWords));
        for (final reaction in ChatReaction.values) {
          await expectReachable(tester, badgeOf(friendsWords, reaction));
        }

        await tester.tap(badgeOf(friendsWords, ChatReaction.like));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final sheet = find.byType(AppSheetPanel);
        await expectReachable(
          tester,
          find.descendant(
            of: sheet,
            matching: find.text(strings.chatWhoReactedTitle),
          ),
          tappable: false,
        );
        expectNoBrokenWords(tester, within: sheet);
      });
    }
  }
}
