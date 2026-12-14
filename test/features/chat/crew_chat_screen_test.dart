// The crew chat (V2CrewChat, V2CrewChatEmpty; Chat piece 2, Builds 3 and
// 4): the event chat's screen in a group's room, with its own top bar,
// notice and empty state, and everything piece 1 gave the event chat
// working in it: sending, the hold menu, reactions, replies, mentions of
// the group's people, delete, report and the "3 new" pill.
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_mention_list.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/crew_chat_empty.dart';
import 'package:rounds/features/chat/crew_chat_faces.dart';
import 'package:rounds/features/home/home_screen.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'chat_hold_kit.dart';
import 'chat_replies_kit.dart';
import 'chat_test_kit.dart';
import 'chat_thread_kit.dart';
import 'crew_chat_kit.dart';

/// The Usuals' crew chat as V2CrewChat draws it, today's part.
ChatWorld talking() {
  final world = ChatWorld(sam);
  world
    ..sayInCrew(alex, 'Lake day before it gets cold?', central(11, 28, 10, 22))
    ..sayInCrew(riley, 'I’m in for that.', central(11, 28, 10, 40))
    ..sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 10, 41));
  return world;
}

Finder get mentionList => inChat(find.byType(ChatMentionList));

void main() {
  testWidgets('the top bar reads "Crew chat" over the group\'s name, back '
      'says Crew, and the notice says messages clear after a year', (
    tester,
  ) async {
    final world = talking();
    await world.openCrewChat(tester);

    final chat = tester.widget<ChatScreen>(find.byType(ChatScreen));
    expect(chat.room, world.crewRoom);
    expect(inChat(find.text(strings.crewChatTitle)), findsOneWidget);
    expect(inChat(find.text('The Usuals')), findsOneWidget);
    expect(inChat(find.text(strings.chatTitle)), findsNothing);
    expect(
      inChat(find.bySemanticsLabel(strings.topBarBack(strings.tabCrew))),
      findsOneWidget,
    );
    expect(inChat(find.text(strings.crewChatNotice)), findsOneWidget);
    expect(inChat(find.text('Saturday works for me.')), findsOneWidget);
    expect(find.byType(AppTabBar).hitTestable(), findsNothing);
    // Opening it marked it read.
    expect(world.chat.reads, [world.crewChatKey]);
  });

  testWidgets('the bell mutes the crew chat, and the Muted pill shows', (
    tester,
  ) async {
    final world = talking();
    await world.openCrewChat(tester);

    await tester.tap(inChat(find.bySemanticsLabel(strings.chatMute)));
    await tester.pumpAndSettle();
    expect(world.chat.mutes.last, (eventId: world.crewChatKey, muted: true));
    expect(inChat(find.text(strings.chatMuted)), findsOneWidget);
    expect(inChat(find.bySemanticsLabel(strings.chatUnmute)), findsOneWidget);
  });

  testWidgets('back goes to the Crew tab when nothing is under it', (
    tester,
  ) async {
    final world = talking();
    await world.pump(tester);
    GoRouter.of(
      tester.element(find.byType(HomeScreen)),
    ).go(AppRoutes.crewChatOn(AppRoutes.home, world.groupId));
    await tester.pumpAndSettle();

    await tester.tap(
      inChat(find.bySemanticsLabel(strings.topBarBack(strings.tabCrew))),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);
    expect(routerPath(tester), anyOf(AppRoutes.home, AppRoutes.crew));
  });

  group('with nothing yet (V2CrewChatEmpty)', () {
    testWidgets('says hi to the group, says who can read it, and shows the '
        'group\'s faces but yours, with no Ask who\'s free yet', (
      tester,
    ) async {
      reduceMotion(tester);
      final world = ChatWorld(sam);
      await world.openCrewChat(tester);

      expect(inChat(find.byType(CrewChatEmpty)), findsOneWidget);
      expect(inChat(find.text(strings.crewChatSayHi('The Usuals'))), findsOne);
      expect(inChat(find.text(strings.crewChatEmptyMessage)), findsOneWidget);
      expect(inChat(find.text(strings.chatEmptyTitle)), findsNothing);
      // Part D's headcount opens from it; until then it isn't there.
      expect(inChat(find.text(strings.crewChatAskWhosFree)), findsNothing);
      final faces = find.descendant(
        of: inChat(find.byType(CrewChatFaces)),
        matching: find.byType(AppAvatar),
      );
      expect(faces, findsNWidgets(5));
      expect(
        find.descendant(
          of: inChat(find.byType(CrewChatFaces)),
          matching: find.text('S'),
        ),
        findsNothing,
      );
      // The box is there to say hi with.
      expect(inChat(find.byType(EditableText)), findsOneWidget);
    });

    testWidgets('the faces drift side to side, each the other way from the '
        'next (Motion 13 tile 4)', (tester) async {
      final world = ChatWorld(sam);
      await world.openCrewChat(tester, settle: false);

      List<double> shifts() => [
        for (final shift in tester.widgetList<Transform>(
          find.descendant(
            of: inChat(find.byType(CrewChatFaces)),
            matching: find.byType(Transform),
          ),
        ))
          shift.transform.getTranslation().x,
      ];
      final before = shifts();
      await tester.pump(const Duration(milliseconds: 500));
      final after = shifts();
      expect(after, isNot(before));
      expect(after[0], -after[1]);
      expect(after[0].abs(), lessThanOrEqualTo(6));
    });

    testWidgets('with Reduce Motion on the faces keep still', (tester) async {
      reduceMotion(tester);
      final world = ChatWorld(sam);
      await world.openCrewChat(tester);
      await tester.pump(const Duration(seconds: 2));
      for (final shift in tester.widgetList<Transform>(
        find.descendant(
          of: inChat(find.byType(CrewChatFaces)),
          matching: find.byType(Transform),
        ),
      )) {
        expect(shift.transform.getTranslation().x, 0);
      }
    });

    testWidgets('the first message sent takes the empty state\'s place', (
      tester,
    ) async {
      final world = ChatWorld(sam);
      await world.openCrewChat(tester, settle: false);

      await type(tester, 'Hi all');
      await tester.tap(inChat(find.bySemanticsLabel(strings.chatSend)));
      await tester.pumpAndSettle();

      expect(world.chat.sends.single.eventId, world.crewChatKey);
      expect(world.chat.sends.single.body, 'Hi all');
      expect(inChat(find.text('Hi all')), findsOneWidget);
      expect(inChat(find.byType(CrewChatEmpty)), findsNothing);
    });
  });

  group('everything an event chat does (Done when 3)', () {
    testWidgets('a reaction from the hold menu goes to the crew chat\'s '
        'message', (tester) async {
      final world = talking();
      await world.openCrewChat(tester);

      await react(tester, 'Saturday works for me.', ChatReaction.like);
      final message = world.chat
          .messagesIn(world.crewChatKey)
          .lastWhere((m) => m.body == 'Saturday works for me.');
      expect(world.chat.reacts.single.messageId, message.id);
      expect(world.chat.reacts.single.reaction, ChatReaction.like);
      expect(badgeOf('Saturday works for me.', ChatReaction.like), findsOne);
    });

    testWidgets('a swipe replies, and the reply answers its message', (
      tester,
    ) async {
      final world = talking();
      await world.openCrewChat(tester);
      final asked = world.chat
          .messagesIn(world.crewChatKey)
          .firstWhere((m) => m.body == 'Lake day before it gets cold?');

      await swipe(tester, 'Lake day before it gets cold?', 80);
      expect(replyBar, findsOneWidget);
      await type(tester, 'Yes please');
      await tapSend(tester);

      expect(world.chat.sends.single.eventId, world.crewChatKey);
      expect(world.chat.sends.single.replyToId, asked.id);
      expect(quoteIn('Yes please'), findsOneWidget);
    });

    testWidgets('@ offers the group\'s people but you, with no answers, '
        'and the message carries the mention', (tester) async {
      final world = talking();
      await world.openCrewChat(tester);

      await type(tester, 'Thanks @');
      expect(mentionList, findsOneWidget);
      for (final person in [jordan, alex, riley]) {
        expect(
          find.descendant(
            of: mentionList,
            matching: find.text(person.firstName),
          ),
          findsOneWidget,
        );
      }
      expect(
        find.descendant(of: mentionList, matching: find.text('Sam')),
        findsNothing,
      );
      expect(
        find.descendant(
          of: mentionList,
          matching: find.text(strings.chatMentionNoReply),
        ),
        findsNothing,
      );

      await type(tester, 'Thanks @Ri');
      await tester.tap(
        find.descendant(of: mentionList, matching: find.text('Riley')),
      );
      await tester.pump();
      await type(tester, '${draft(tester)}for driving');
      await tapSend(tester);
      expect(world.chat.sends.single.mentions, [riley.id]);
    });

    testWidgets('your own message can be deleted, and a friend\'s reported', (
      tester,
    ) async {
      final world = talking();
      final mine = world.sayInCrew(
        sam,
        'I’ll host if people want.',
        central(11, 28, 10, 50),
      );
      await world.openCrewChat(tester);

      await holdOn(tester, 'I’ll host if people want.');
      await tester.tap(holdItem(strings.chatDelete));
      await tester.pumpAndSettle();
      await tester.tap(sheetButton(strings.chatDeleteConfirm));
      await tester.pumpAndSettle();
      expect(world.chat.deletes, [mine.id]);

      await holdOn(tester, 'Saturday works for me.');
      await tester.tap(holdItem(strings.chatReport));
      await tester.pumpAndSettle();
      await tester.tap(sheetButton(strings.chatReportConfirm));
      await tester.pumpAndSettle();
      expect(world.chat.reports, hasLength(1));
      expect(bubbleOf('Saturday works for me.'), findsNothing);
      expect(inChat(find.text(strings.chatReportedMessage)), findsOneWidget);
    });

    testWidgets('a friend\'s message lands live, and while you read further '
        'up the "3 new" pill counts what came', (tester) async {
      final world = ChatWorld(sam);
      for (var i = 0; i < 40; i++) {
        world.sayInCrew(
          riley,
          'Filler $i',
          central(11, 28, 6 + i ~/ 60, i % 60),
        );
      }
      await world.openCrewChat(tester);
      final position = threadPosition(tester);
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();

      for (final minute in [0, 1, 2]) {
        world.sayInCrew(jordan, 'New $minute', central(11, 28, 12, minute));
      }
      world.chat.announce(world.crewChatKey);
      await tester.pumpAndSettle();
      expect(inChat(find.text(strings.chatNewBelow(3))), findsOneWidget);

      await tester.tap(inChat(find.text(strings.chatNewBelow(3))));
      await tester.pumpAndSettle();
      expect(inChat(find.text('New 2')).hitTestable(), findsOneWidget);
    });

    testWidgets('a change heard in an event\'s chat doesn\'t read the crew '
        'chat again', (tester) async {
      final world = talking();
      final id = world.friendsgiving();
      await world.openCrewChat(tester);
      final reads = world.chat.messageReads;

      world.say(id, jordan, 'Pie?', central(11, 28, 11));
      world.chat.announce(id);
      await tester.pumpAndSettle();
      expect(world.chat.messageReads, reads);
      expect(inChat(find.text('Pie?')), findsNothing);
    });
  });
}
