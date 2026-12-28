// limits-1, the Join: what Parts B and C built, together in one crew chat.
// Part B's tests hold the hold menu's seventh spot and Part C's hold the
// crew chat's lines, each without the other. These open one crew chat and
// look at both (Done when 4, 5 and 7), and at where the locked line leads:
// the Buy screen, over the chat (plus-1).
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/setup/setup_gate.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/features/chat/chat_locked_line.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/home/home_screen.dart';
import 'package:rounds/features/group_theme/group_theme_screen.dart';
import 'package:rounds/features/plus/buy/buy_header.dart';
import 'package:rounds/features/plus/buy/buy_screen.dart';
import 'package:rounds/features/plus/pass/pass_providers.dart';
import 'package:rounds/features/plus/store/plus_store_event.dart';
import 'package:rounds/features/plus/store/plus_store_providers.dart';

import '../../support/app_harness.dart';
import '../../support/fake_emoji_keyboard.dart';
import '../../support/fake_group_limits_repository.dart';
import '../../support/fake_pass_repository.dart';
import '../../support/fake_plus_store.dart';
import '../../support/router_path.dart';
import '../plus/manage/plus_row_kit.dart' show passOf;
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

  group('the locked line leads to the Buy screen', () {
    /// The Usuals' crew chat over Home, its Rounds+ ended, and the Buy
    /// screen its locked line opened, selling from [FakePlusStore].
    Future<(ChatWorld, FakePlusStore)> buying(WidgetTester tester) async {
      final world = crewWorld();
      final store = FakePlusStore();
      world.overrides.add(plusStoreProvider.overrideWithValue(store));
      world.groupLimits.byGroup[world.groupId] = fakeLapsedGroupLimits(
        lockedBefore: lock,
        clearsAt: goes,
      );
      await world.openCrewChat(tester);
      await tester.tap(find.byType(ChatLockedLine));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.plusBuy(world.groupId));
      expect(find.byType(BuyScreen), findsOneWidget);
      return (world, store);
    }

    /// The server turns Sam's Rounds+ on, and the phone hears.
    void turnOn(WidgetTester tester, ChatWorld world) {
      final passes =
          ProviderScope.containerOf(
                tester.element(find.byType(BuyScreen)),
              ).read(passRepositoryProvider)
              as FakePassRepository;
      passes.byGroup[world.groupId] = passOf(sam, me: sam);
      world.groupLimits.change(world.groupId, fakePlusGroupLimits);
    }

    testWidgets('and closing it comes back to the chat', (tester) async {
      await buying(tester);
      await tester.tap(find.byType(BuyClose));
      await tester.pumpAndSettle();
      expect(find.byType(BuyScreen), findsNothing);
      expect(inChat(find.text(lockedWords)).hitTestable(), findsOneWidget);
    });

    testWidgets('restored there, the chat says it is back on, and nothing '
        'is locked', (tester) async {
      final (world, store) = await buying(tester);
      await tester.tap(find.text(strings.plusBuyRestore));
      await tester.pump();
      turnOn(tester, world);
      store.say(PlusStoreEvent.turnedOn);
      await tester.pump();
      await tester.pump(AppDurations.durationSlow);
      await tester.pump(AppDurations.durationSlow);
      await tester.pump(AppDurations.durationBase);
      expect(find.byType(BuyScreen), findsNothing);
      expect(
        inChat(find.text('Rounds+ is back on for The Usuals.')).hitTestable(),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(inChat(find.text(lockedWords)), findsNothing);
    });

    testWidgets('bought there, a good first thing closes the chat and opens '
        'its page', (tester) async {
      final (world, store) = await buying(tester);
      await tester.tap(find.text(strings.plusBuyGetYearly(r'$24.99')).first);
      await tester.pump();
      await tester.pump(AppDurations.durationBase);
      turnOn(tester, world);
      store.say(PlusStoreEvent.turnedOn);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(strings.plusBuyFirstTheme));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.plusBuyFirstTheme));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ChatScreen), findsNothing);
      expect(
        tester.widget<GroupThemeScreen>(find.byType(GroupThemeScreen)).groupId,
        world.groupId,
      );
    });

    testWidgets('for another of your groups, without switching to it', (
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

      expect(routerPath(tester), AppRoutes.plusBuy(other));
      expect(tester.takeException(), isNull);
      expect(
        ProviderScope.containerOf(
          tester.element(find.byType(BuyScreen)),
        ).read(currentGroupIdProvider),
        world.groupId,
      );
    });
  });
}
