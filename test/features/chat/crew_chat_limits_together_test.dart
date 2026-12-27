// limits-1, the Join: what Parts B and C built, together in one crew chat.
// Part B's tests hold the hold menu's seventh spot and Part C's hold the
// crew chat's lines, each without the other. These open one crew chat and
// look at both (Done when 4, 5 and 7), and at where the locked line leads
// now that it calls the app's one way to Rounds+.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/features/chat/chat_locked_line.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/manage/manage_screen.dart';

import '../../support/app_harness.dart';
import '../../support/fake_emoji_keyboard.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/router_path.dart';
import 'chat_any_emoji_kit.dart';
import 'chat_hold_kit.dart';
import 'chat_test_kit.dart';
import 'crew_chat_kit.dart';

/// A year before the test's noon: what was sent at or before it is locked.
final lock = noonInCentral.subtract(const Duration(days: 365));

/// Thursday, Jan 14, 2027 at 3 AM Central: when the locked messages go.
final goes = DateTime.utc(2027, 1, 14, 9);

const lockedWords =
    'Older messages are locked until Rounds+ is renewed. They’re deleted on '
    'Thu, Jan 14.';
const clearsWords = 'Messages clear after a year';
const keptWords = 'Messages are kept';

/// The Usuals' crew chat with Jordan's message in it, Sam signed in, and
/// the phone's emoji keyboard on a fake.
ChatWorld crewWorld() {
  final world = ChatWorld(sam);
  useKeyboard(world, FakeEmojiKeyboard());
  world.sayInCrew(jordan, friendsWords, central(11, 28, 11, 40));
  return world;
}

/// Closes the hold menu, as a tap outside it does.
Future<void> letGo(WidgetTester tester) async {
  await tester.tapAt(const Offset(1, 1));
  await tester.pumpAndSettle();
  expect(holdMenu, findsNothing);
}

void main() {
  testWidgets('Done when 4: a group that never had Rounds+ sees nothing '
      'about it in its crew chat, with the hold menu shut or open, and no '
      'seventh spot', (tester) async {
    final world = crewWorld();
    await world.openCrewChat(tester);

    expect(inChat(find.text(clearsWords)), findsOneWidget);
    expect(find.byType(ChatLockedLine), findsNothing);
    expect(find.textContaining('Rounds+'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'Rounds\+')), findsNothing);

    await holdOn(tester, friendsWords);

    for (final reaction in ChatReaction.values) {
      expect(reactionButton(reaction), findsOneWidget);
    }
    expect(emojiSpot, findsNothing);
    expect(find.bySemanticsLabel(strings.chatReactMoreLabel), findsNothing);
    expect(find.textContaining('Rounds+'), findsNothing);
    expect(find.bySemanticsLabel(RegExp(r'Rounds\+')), findsNothing);
  });

  testWidgets('Done when 5: when the group gets Rounds+ with its crew chat '
      'open, the top says the messages are kept and the hold menu gains '
      'the seventh spot; when it ends, both go back', (tester) async {
    final world = crewWorld();
    await world.openCrewChat(tester);
    expect(inChat(find.text(clearsWords)), findsOneWidget);
    await holdOn(tester, friendsWords);
    expect(emojiSpot, findsNothing);
    await letGo(tester);

    world.groupLimits.change(world.groupId, fakePlusGroupLimits);
    await tester.pumpAndSettle();
    expect(inChat(find.text(keptWords)), findsOneWidget);
    expect(inChat(find.text(clearsWords)), findsNothing);
    await holdOn(tester, friendsWords);
    expect(emojiSpot, findsOneWidget);
    await letGo(tester);

    world.groupLimits.change(world.groupId, fakeFreeGroupLimits);
    await tester.pumpAndSettle();
    expect(inChat(find.text(clearsWords)), findsOneWidget);
    expect(inChat(find.text(keptWords)), findsNothing);
    await holdOn(tester, friendsWords);
    expect(emojiSpot, findsNothing);
    for (final reaction in ChatReaction.values) {
      expect(reactionButton(reaction), findsOneWidget);
    }
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('Done when 7: a group whose Rounds+ ended has the locked '
      'line and the six. An emoji given before it ended stays and can be '
      'taken back, and then the seventh spot is gone', (tester) async {
    final world = ChatWorld(sam);
    useKeyboard(world, FakeEmojiKeyboard());
    world.groupLimits.byGroup[world.groupId] = fakeLapsedGroupLimits(
      lockedBefore: lock,
      clearsAt: goes,
    );
    final message = world.sayInCrew(
      jordan,
      friendsWords,
      central(11, 28, 11, 40),
    );
    world.chat.addReaction(message.id, sam.id, pie);
    await world.openCrewChat(tester);

    expect(inChat(find.text(lockedWords)), findsOneWidget);
    expect(inChat(find.text(clearsWords)), findsOneWidget);
    expect(badgeOf(friendsWords, pie), findsOneWidget);

    await holdOn(tester, friendsWords);
    // The menu itself says nothing about Rounds+, over a chat that does.
    expect(
      find.descendant(of: holdMenu, matching: find.textContaining('Rounds+')),
      findsNothing,
    );
    expect(reactionButton(pie), findsOneWidget);
    await tester.tap(reactionButton(pie));
    await tester.pumpAndSettle();
    expect(badgeOf(friendsWords, pie), findsNothing);

    await holdOn(tester, friendsWords);
    expect(emojiSpot, findsNothing);
    expect(emojiInRow, findsNothing);
    for (final reaction in ChatReaction.values) {
      expect(reactionButton(reaction), findsOneWidget);
    }
    await letGo(tester);
    expect(inChat(find.text(lockedWords)), findsOneWidget);
  });

  group('the locked line leads where "See Rounds+" does', () {
    testWidgets('in the selected group, to its Group settings', (tester) async {
      final world = crewWorld();
      world.groupLimits.byGroup[world.groupId] = fakeLapsedGroupLimits(
        lockedBefore: lock,
        clearsAt: goes,
      );
      await world.openCrewChat(tester);

      await tester.tap(find.byType(ChatLockedLine));
      await tester.pumpAndSettle();

      expect(routerPath(tester), AppRoutes.crewManage);
    });

    testWidgets('in another of your groups, to that group\'s settings '
        'without switching to it, and Back leads to Your groups', (
      tester,
    ) async {
      final world = crewWorld();
      final other = world.crew.addGroup(
        name: 'Book club',
        members: [sam.id, jordan.id],
      );
      world.groupLimits.byGroup[other] = fakeLapsedGroupLimits(
        lockedBefore: lock,
        clearsAt: goes,
      );
      world.chat.addText(
        crewKey(other),
        authorId: jordan.id,
        body: 'Chapter nine by Friday.',
        sentAt: central(11, 28, 9, 30),
      );
      await world.pump(tester);
      final router = GoRouter.of(tester.element(find.byType(HomeScreen)));
      unawaited(router.push(AppRoutes.crewChatOn(AppRoutes.home, other)));
      await tester.pumpAndSettle();
      expect(inChat(find.text(lockedWords)), findsOneWidget);

      await tester.tap(find.byType(ChatLockedLine));
      await tester.pumpAndSettle();

      expect(
        routerPath(tester),
        AppRoutes.youGroupManageOn(AppRoutes.home, other),
      );
      expect(
        tester.widget<ManageScreen>(find.byType(ManageScreen).last).groupId,
        other,
      );
      expect(tester.takeException(), isNull);
      expect(
        ProviderScope.containerOf(
          tester.element(find.byType(ManageScreen).last),
        ).read(currentGroupIdProvider),
        world.groupId,
      );

      GoRouter.of(tester.element(find.byType(ManageScreen))).pop();
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.youGroupsOn(AppRoutes.home));
    });
  });
}
