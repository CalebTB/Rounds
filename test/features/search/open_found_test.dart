// search-1 Done when 3, 5, 6 and 7, and Motions 76 and 77 (Part C): the
// crew chat's glass with Rounds+ and nothing without; a message result
// opens its chat on that message, lit, however old it is; Back comes back
// to the results; the round arrow goes to today; one that is gone says so.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_composer.dart';
import 'package:rounds/features/chat/chat_new_below_pill.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_room.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat/chat_thread_controller.dart';
import 'package:rounds/features/chat/chat_top_bar.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/search/found_event_row.dart';
import 'package:rounds/features/search/search_field.dart';

import '../../support/app_harness.dart';
import '../poll/poll_motion_test.dart' show reduceMotion;
import 'found_chat_kit.dart';
import 'search_test_kit.dart';

/// The top chat's back, to the search. Its name shows where it fits, and
/// the test's wide letters don't always.
final Finder backToSearch = inTopChat(
  find.bySemanticsLabel(strings.topBarBack(strings.searchBack)),
);

void main() {
  group('the crew chat\'s glass', () {
    testWidgets('with Rounds+ it sits before the bell and opens search, '
        'messages first, and Cancel comes back to the chat', (tester) async {
      final world = FoundWorld();
      await world.openCrewChat(tester);

      expect(inTopChat(glass), findsOneWidget);
      expect(
        tester.getCenter(glass).dx,
        lessThan(tester.getCenter(find.bySemanticsLabel(strings.chatMute)).dx),
      );
      await tester.tap(glass);
      await tester.pumpAndSettle();
      await typeSearch(tester, 'lake');

      expect(searchPage, findsOneWidget);
      expect(
        tester.getTopLeft(resultOf(lakeDayWords)).dy,
        lessThan(tester.getTopLeft(find.byType(FoundEventRow).first).dy),
      );
      await tester.tap(find.text(strings.searchCancel));
      await tester.pumpAndSettle();
      expect(searchPage, findsNothing);
      expect(find.byType(ChatScreen), findsOneWidget);
    });

    testWidgets('without Rounds+ there is no glass, gap or word of search', (
      tester,
    ) async {
      final world = FoundWorld(plus: false);
      await world.openCrewChat(tester);

      expect(glass, findsNothing);
      expect(find.bySemanticsLabel(strings.searchGlass), findsNothing);
      expect(
        find.descendant(
          of: find.byType(ChatTopBar),
          matching: find.byType(AppIconButton),
        ),
        findsOneWidget,
      );
      final title = tester.getCenter(find.text(strings.crewChatTitle));
      final bell = tester.getRect(find.bySemanticsLabel(strings.chatMute));

      // It starts while the chat is open: the glass pops in, once, and
      // nothing else moves.
      world.setPlus(true);
      await tester.pump();
      await tester.pump();
      expect(glass, findsOneWidget);
      expect(
        find.descendant(of: glass, matching: find.byType(ScaleTransition)),
        findsOneWidget,
      );
      await tester.pumpAndSettle();
      expect(tester.getCenter(find.text(strings.crewChatTitle)), title);
      expect(tester.getRect(find.bySemanticsLabel(strings.chatMute)), bell);

      // And goes when it ends.
      world.setPlus(false);
      await tester.pumpAndSettle();
      expect(glass, findsNothing);
    });

    testWidgets('an event\'s chat has none', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, plungeWords);
      expect(inTopChat(glass), findsNothing);
      expect(
        inTopChat(find.bySemanticsLabel(strings.searchGlass)),
        findsNothing,
      );
    });
  });

  group('a message in the crew chat', () {
    testWidgets('opens the chat on it, in the middle, with the messages '
        'around it; nothing is marked read', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      world.chat.reads.clear();
      await openResult(tester, lakeDayWords);

      expect(inTopChat(find.text(strings.crewChatTitle)), findsOneWidget);
      expect(backToSearch, findsOneWidget);
      expect(inTopChat(find.text('The Usuals')), findsOneWidget);
      final thread = tester.getRect(inTopChat(find.byType(CustomScrollView)));
      final at = tester.getRect(bubbleOf(lakeDayWords));
      expect(at.center.dy, closeTo(thread.center.dy, 1));
      expect(inTopChat(find.text('Same time next year?')), findsOneWidget);
      expect(inTopChat(find.text('Home. Sunburned. Happy.')), findsOneWidget);
      expect(threadOf(tester, world.crewRoom).past, isTrue);
      expect(world.chat.reads, isEmpty);

      // Back: the results as they were, and the chat closed unread.
      await tester.tap(backToSearch);
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsNothing);
      expect(resultOf(lakeDayWords), findsOneWidget);
      final field = find.descendant(
        of: find.byType(SearchField),
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(field).controller.text, 'lake');
      expect(world.chat.reads, isEmpty);
      expect(world.search.asked, hasLength(1));
    });

    testWidgets('Motion 77: the chat is on it as it slides in; once in, its '
        'ring grows and fades and the arrow pops in', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await tester.ensureVisible(resultOf(lakeDayWords));
      await tester.pumpAndSettle();
      await tester.tap(resultOf(lakeDayWords));
      while (find.byType(ChatScreen).evaluate().isEmpty) {
        await tester.pump();
      }
      await tester.pump();
      await tester.pump(AppDurations.durationBase ~/ 2);
      final slid = tester.getTopLeft(topChat).dx;
      expect(slid, greaterThan(0));
      final thread = tester.getRect(inTopChat(find.byType(CustomScrollView)));
      expect(
        tester.getRect(bubbleOf(lakeDayWords)).center.dy,
        closeTo(thread.center.dy, 1),
      );
      expect(glowOf(tester, lakeDayWords), 0);
      expect(toNewest, findsNothing);

      await tester.pump(AppDurations.durationBase);
      await tester.pump();
      await tester.pump(AppDurations.durationFast);
      expect(tester.getTopLeft(topChat).dx, 0);
      expect(glowOf(tester, lakeDayWords), greaterThan(0));
      expect(toNewest, findsOneWidget);
      await tester.pump(AppDurations.durationSlow * 2);
      expect(glowOf(tester, lakeDayWords), 0);
      expect(toNewest, findsOneWidget);
    });

    testWidgets('Reduce Motion: the ring is there whole and only fades', (
      tester,
    ) async {
      reduceMotion(tester);
      final world = FoundWorld();
      await world.findLake(tester);
      await tester.ensureVisible(resultOf(lakeDayWords));
      await tester.pumpAndSettle();
      await tester.tap(resultOf(lakeDayWords));
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        if (toNewest.evaluate().isNotEmpty) break;
      }
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(glowOf(tester, lakeDayWords), ChatReplyAmounts.glowSpread);
      expect(
        find.descendant(
          of: find.byType(ChatToNewestButton),
          matching: find.byType(ScaleTransition),
        ),
        findsNothing,
      );
      await tester.pumpAndSettle();
    });

    testWidgets('the arrow crossfades to the newest, which marks the chat '
        'read, and then goes', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      expect(toNewest, findsOneWidget);
      expect(inTopChat(find.text('I’ll bring the pie.')), findsNothing);

      world.chat.reads.clear();
      await tester.tap(toNewest);
      await tester.pump();
      await tester.pump();
      await tester.pump(AppDurations.durationFast ~/ 2);
      // Both show as one fades into the other, the newest never scrolling.
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
      expect(inTopChat(find.text(lakeDayWords)), findsOneWidget);
      await tester.pumpAndSettle();
      expect(inTopChat(find.text(lakeDayWords)), findsNothing);
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
      expect(toNewest, findsNothing);
      expect(threadOf(tester, world.crewRoom).past, isFalse);
      expect(world.chat.reads, [world.crewKey]);
    });

    testWidgets('over a crew chat already open, the arrow shows what came '
        'meanwhile and marks it read', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester, fromCrewChat: true);
      await openResult(tester, lakeDayWords);
      world.chat.addText(
        world.crewKey,
        authorId: jordan.id,
        body: 'Who took the pie?',
      );
      world.chat.announce(world.crewKey);
      await tester.pumpAndSettle();
      world.chat.reads.clear();
      await tester.tap(toNewest);
      await tester.pumpAndSettle();
      expect(inTopChat(find.text('Who took the pie?')), findsOneWidget);
      expect(world.chat.reads, [world.crewKey]);
    });

    testWidgets('sending from the past goes to today, where it lands', (
      tester,
    ) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      await tester.enterText(
        find.descendant(
          of: find.byType(ChatComposer),
          matching: find.byType(EditableText),
        ),
        'It’s in my trunk.',
      );
      await tester.pump();
      await tester.tap(find.bySemanticsLabel(strings.chatSend));
      await tester.pumpAndSettle();

      expect(inTopChat(find.text('It’s in my trunk.')), findsOneWidget);
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
      expect(world.chat.sends, hasLength(1));
      expect(toNewest, findsNothing);
    });

    testWidgets('reading on both ways gets to the oldest and to the newest, '
        'none dropped or doubled, nothing jumping', (tester) async {
      final world = FoundWorld(since: 260);
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      final scroll = tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: inTopChat(find.byType(CustomScrollView)),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      // Down, a bit at a time, until it is the chat as it stands.
      for (var i = 0; i < 400; i++) {
        if (!threadOf(tester, world.crewRoom).past &&
            scroll.pixels <= scroll.minScrollExtent) {
          break;
        }
        final before = scroll.pixels;
        await tester.drag(
          inTopChat(find.byType(CustomScrollView)),
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();
        // Never taken along by the page that came in.
        expect(before - scroll.pixels, lessThan(1200));
      }
      expect(threadOf(tester, world.crewRoom).past, isFalse);
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
      expect(toNewest, findsNothing);
      // And up to the first message of all.
      for (var i = 0; i < 400; i++) {
        if (inTopChat(find.text('Before the lake 0')).evaluate().isNotEmpty) {
          break;
        }
        await tester.drag(
          inTopChat(find.byType(CustomScrollView)),
          const Offset(0, 500),
        );
        await tester.pumpAndSettle();
      }
      expect(
        [
          for (final message in threadOf(
            tester,
            world.crewRoom,
          ).thread!.messages)
            message.id,
        ],
        [
          for (final message in world.chat.messagesIn(world.crewKey))
            message.id,
        ],
      );
    });

    testWidgets('Done when 6: one more than 2,000 messages back lands on the '
        'right message, in one read either side', (tester) async {
      final world = FoundWorld(since: 2100);
      await world.findLake(tester);
      world.chat.pages.clear();
      world.chat.pagesFrom.clear();
      await openResult(tester, lakeDayWords);

      final thread = tester.getRect(inTopChat(find.byType(CustomScrollView)));
      expect(
        tester.getRect(bubbleOf(lakeDayWords)).center.dy,
        closeTo(thread.center.dy, 1),
      );
      expect(world.chat.pages, hasLength(1));
      expect(world.chat.pagesFrom, hasLength(1));
      expect(
        threadOf(tester, world.crewRoom).thread!.messages.length,
        lessThan(120),
      );
    });

    testWidgets('what comes while the past shows waits for today, and '
        'nothing is marked read by it', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      world.chat.reads.clear();
      world.chat.addText(
        world.crewKey,
        authorId: jordan.id,
        body: 'Who took the pie?',
      );
      world.chat.announce(world.crewKey);
      await tester.pumpAndSettle();
      expect(find.text('Who took the pie?'), findsNothing);
      expect(threadOf(tester, world.crewRoom).past, isTrue);
      expect(world.chat.reads, isEmpty);
      // The past itself still answers: a reaction shows, and the bell.
      await tester.tap(inTopChat(find.bySemanticsLabel(strings.chatMute)));
      await tester.pumpAndSettle();
      expect(threadOf(tester, world.crewRoom).past, isTrue);
      expect(threadOf(tester, world.crewRoom).thread!.muted, isTrue);

      await tester.tap(toNewest);
      await tester.pumpAndSettle();
      expect(inTopChat(find.text('Who took the pie?')), findsOneWidget);
    });

    testWidgets('a message a friend deletes goes from the past too, and '
        'nothing is marked read', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      final before = threadOf(tester, world.crewRoom).thread!.messages;
      world.chat.reads.clear();
      world.chat.deletedByWriter(
        before.singleWhere((m) => m.body == 'Same time next year?').id,
      );
      await tester.pumpAndSettle();

      expect(find.text('Same time next year?'), findsNothing);
      expect(bubbleOf(lakeDayWords), findsOneWidget);
      final now = threadOf(tester, world.crewRoom);
      expect(now.past, isTrue);
      expect(now.thread!.messages, hasLength(before.length - 1));
      expect(now.thread!.messages.last.id, before.last.id);
      expect(toNewest, findsOneWidget);
      expect(world.chat.reads, isEmpty);
    });

    testWidgets('a message deleted from the past goes, and the rest stay', (
      tester,
    ) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      final first = threadOf(tester, world.crewRoom).thread!.messages.first.id;
      await tester.longPress(find.text('Same dock too.'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.chatDelete).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.chatDeleteConfirm));
      await tester.pumpAndSettle();

      expect(find.text('Same dock too.'), findsNothing);
      expect(find.text(lakeDayWords), findsOneWidget);
      final now = threadOf(tester, world.crewRoom);
      expect(now.past, isTrue);
      // From the same first message on, with no hole.
      final ids = [for (final message in now.thread!.messages) message.id];
      final stored = [
        for (final message in world.chat.messagesIn(world.crewKey)) message.id,
      ];
      final from = stored.indexOf(first);
      expect(ids, stored.sublist(from, from + ids.length));
    });

    testWidgets('a message deleted from a long stretch of the past goes too', (
      tester,
    ) async {
      final world = FoundWorld(since: 1500);
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      final thread = ProviderScope.containerOf(
        tester.element(topChat),
      ).read(chatThreadProvider(world.crewRoom).notifier);
      for (var i = 0; i < 6; i++) {
        expect(await thread.loadNewer(), isTrue);
      }
      final shown = threadOf(tester, world.crewRoom).thread!.messages;
      expect(shown.length, greaterThan(600));
      final mine = shown.lastWhere((m) => m.body == 'Same dock too.');
      await world.chat.delete(world.crewRoom, mine.id);
      await thread.refresh();
      await tester.pumpAndSettle();

      final now = threadOf(tester, world.crewRoom);
      expect(now.past, isTrue);
      final ids = [for (final message in now.thread!.messages) message.id];
      expect(ids, isNot(contains(mine.id)));
      expect(
        ids,
        containsAll([
          for (final m in shown)
            if (m != mine) m.id,
        ]),
      );
    });

    testWidgets('when today can\'t be read the arrow says so and the past '
        'stays; Try again goes', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, lakeDayWords);
      world.chat.messagesFailure = const ChatFailure(ChatFailureKind.offline);
      await tester.tap(toNewest);
      await tester.pump();
      await tester.pump(AppDurations.durationSlow);
      expect(find.text(strings.chatLoadFailedTitle), findsOneWidget);
      expect(find.text(lakeDayWords), findsOneWidget);
      expect(threadOf(tester, world.crewRoom).past, isTrue);

      world.chat.messagesFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
    });

    testWidgets('when today can\'t be read but the phone kept a copy, the '
        'arrow shows that', (tester) async {
      final world = FoundWorld();
      await world.openCrewChat(tester);
      await tester.tap(
        find.bySemanticsLabel(strings.topBarBack(strings.tabCrew)),
      );
      await tester.pumpAndSettle();
      await tester.tap(tabBarLabel(strings.tabEvents));
      await tester.pumpAndSettle();
      await tester.tap(glass);
      await tester.pumpAndSettle();
      await typeSearch(tester, 'lake');
      await openResult(tester, lakeDayWords);
      world.chat.messagesFailure = const ChatFailure(ChatFailureKind.offline);
      await tester.tap(toNewest);
      await tester.pumpAndSettle();
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
      expect(find.text(strings.chatLoadFailedTitle), findsNothing);
    });

    testWidgets('one on the newest page opens the chat as it stands, on it', (
      tester,
    ) async {
      final world = FoundWorld();
      await world.findLake(tester);
      await openResult(tester, todayWords);

      expect(bubbleOf(todayWords), findsOneWidget);
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
      expect(threadOf(tester, world.crewRoom).past, isFalse);
      expect(toNewest, findsNothing);
    });

    testWidgets('found from the crew chat itself: its glass goes back to '
        'the search, and Cancel to the chat as it was left', (tester) async {
      final world = FoundWorld();
      await world.findLake(tester, fromCrewChat: true);
      await openResult(tester, lakeDayWords);
      expect(find.text(lakeDayWords), findsOneWidget);

      await tester.tap(inTopChat(find.bySemanticsLabel(strings.searchGlass)));
      await tester.pumpAndSettle();
      expect(searchPage, findsOneWidget);
      expect(resultOf(lakeDayWords), findsOneWidget);

      await tester.tap(find.text(strings.searchCancel));
      await tester.pumpAndSettle();
      expect(searchPage, findsNothing);
      expect(inTopChat(find.text('I’ll bring the pie.')), findsOneWidget);
      expect(inTopChat(find.text(strings.tabHome)), findsNothing);
      expect(inTopChat(find.text(strings.tabCrew)), findsOneWidget);
      expect(threadOf(tester, world.crewRoom).past, isFalse);
      expect(toNewest, findsNothing);
    });
  });

  testWidgets('a message in an event\'s chat opens that chat on it: "Chat" '
      'over the event\'s name, back to the results', (tester) async {
    final world = FoundWorld();
    await world.findLake(tester);
    await openResult(tester, plungeWords);

    expect(inTopChat(find.text(strings.chatTitle)), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(ChatTopBar),
        matching: find.text('Polar plunge'),
      ),
      findsOneWidget,
    );
    expect(bubbleOf(plungeWords), findsOneWidget);
    expect(toNewest, findsNothing);
    await tester.tap(backToSearch);
    await tester.pumpAndSettle();
    expect(resultOf(plungeWords), findsOneWidget);
  });

  testWidgets('an event\'s chat opened from its page over the search is as '
      'any chat: on the newest, back to the event', (tester) async {
    final world = FoundWorld();
    await world.findLake(tester);
    await tester.tap(find.text('Polar plunge').first);
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text(strings.chatTitle),
      200,
      scrollable: find
          .descendant(
            of: find.byType(EventScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text(strings.chatTitle));
    await tester.pumpAndSettle();
    expect(backToSearch, findsNothing);
    expect(inTopChat(find.text('Dry coward.')), findsOneWidget);
  });

  group('V2SearchGone', () {
    testWidgets('a deleted message says so and the results stay', (
      tester,
    ) async {
      final world = FoundWorld();
      await world.findLake(tester);
      world.chat.hidden.add('m3');
      await tester.ensureVisible(resultOf(lakeDayWords));
      await tester.pumpAndSettle();
      await tester.tap(resultOf(lakeDayWords));
      await tester.pump();
      await tester.pump(AppDurations.durationSlow);

      expect(find.text(strings.searchMessageGone), findsOneWidget);
      expect(find.byType(ChatScreen), findsNothing);
      expect(resultOf(lakeDayWords), findsOneWidget);
      expect(world.chat.reads, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 1));
    });

    testWidgets('a chat that can\'t be read says so, and Try again opens it', (
      tester,
    ) async {
      final world = FoundWorld();
      await world.findLake(tester);
      world.chat.messageFailure = const ChatFailure(ChatFailureKind.offline);
      await tester.ensureVisible(resultOf(lakeDayWords));
      await tester.pumpAndSettle();
      await tester.tap(resultOf(lakeDayWords));
      await tester.pump();
      await tester.pump(AppDurations.durationSlow);
      expect(find.text(strings.chatLoadFailedTitle), findsOneWidget);
      expect(find.byType(ChatScreen), findsNothing);

      world.chat.messageFailure = null;
      await tester.tap(find.text(strings.toastRetry));
      await tester.pumpAndSettle();
      expect(bubbleOf(lakeDayWords), findsOneWidget);
    });
  });

  testWidgets('a message slow to read doesn\'t open over an event opened '
      'meanwhile', (tester) async {
    final world = FoundWorld();
    await world.findLake(tester);
    final hold = world.chat.messagesHold = Completer<void>();
    await tester.tap(resultOf(lakeDayWords));
    await tester.pump();
    await tester.tap(find.byType(FoundEventRow).first);
    await tester.pumpAndSettle();
    expect(find.byType(EventScreen), findsOneWidget);
    world.chat.messagesHold = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsNothing);
    expect(find.byType(EventScreen), findsOneWidget);
  });

  testWidgets('a crew message slow to read leaves the crew chat as it is '
      'when search is cancelled meanwhile', (tester) async {
    final world = FoundWorld();
    await world.findLake(tester, fromCrewChat: true);
    await tester.ensureVisible(resultOf(lakeDayWords));
    await tester.pumpAndSettle();
    final hold = world.chat.messagesHold = Completer<void>();
    await tester.tap(resultOf(lakeDayWords));
    await tester.pump();
    world.chat.messagesHold = null;
    await tester.tap(find.text(strings.searchCancel));
    await tester.pumpAndSettle();
    hold.complete();
    await tester.pumpAndSettle();

    expect(searchPage, findsNothing);
    expect(threadOf(tester, world.crewRoom).past, isFalse);
    world.chat.addText(
      world.crewKey,
      authorId: jordan.id,
      body: 'Who took the pie?',
    );
    world.chat.announce(world.crewKey);
    await tester.pumpAndSettle();
    expect(inTopChat(find.text('Who took the pie?')), findsOneWidget);
  });

  testWidgets('an event\'s chat opened while its found message is still '
      'being read opens as any does', (tester) async {
    final world = FoundWorld();
    await world.findLake(tester);
    await tester.ensureVisible(resultOf(plungeWords));
    await tester.pumpAndSettle();
    final hold = world.chat.messagesHold = Completer<void>();
    await tester.tap(resultOf(plungeWords));
    await tester.pump();
    world.chat.messagesHold = null;
    GoRouter.of(tester.element(searchPage))
        .push(AppRoutes.chatOn(AppRoutes.search(world.groupId), world.plunge))
        .ignore();
    await tester.pumpAndSettle();
    expect(inTopChat(find.text('Dry coward.')), findsOneWidget);

    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(inTopChat(find.text('Dry coward.')), findsOneWidget);
    expect(threadOf(tester, ChatRoom.event(world.plunge)).past, isFalse);
  });

  testWidgets('two taps open one chat', (tester) async {
    final world = FoundWorld();
    await world.findLake(tester);
    await tester.ensureVisible(resultOf(lakeDayWords));
    await tester.pumpAndSettle();
    world.chat.messagesHold = Completer<void>();
    await tester.tap(resultOf(lakeDayWords));
    await tester.pump();
    await tester.tap(resultOf(lakeDayWords));
    await tester.pump();
    world.chat.messagesHold!.complete();
    world.chat.messagesHold = null;
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  group('Done when 7: the found chats hold', () {
    for (final (size, phone) in [
      ('a small phone', smallestPhone),
      ('a large phone', largestPhone),
    ]) {
      for (final scale in phoneTextScales) {
        testWidgets('on $size at ${scale}x text', (tester) async {
          final world = FoundWorld();
          await world.findLake(
            tester,
            fromCrewChat: true,
            phone: phone,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);
          await openResult(tester, lakeDayWords);
          expect(tester.takeException(), isNull);
          expect(bubbleOf(lakeDayWords), findsOneWidget);
          expect(toNewest.hitTestable(), findsOneWidget);
          final bell = tester.getRect(
            inTopChat(find.bySemanticsLabel(strings.chatMute)),
          );
          expect(bell.width, greaterThanOrEqualTo(AppSizes.tapMin));
          final back = tester.getRect(backToSearch);
          expect(back.width, greaterThanOrEqualTo(AppSizes.tapMin));
        });
      }
    }
  });
}
