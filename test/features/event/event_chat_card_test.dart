// The event page's Chat card (MvpEvent; Sprint 9): "Chat" with the coral
// count of new messages, the last message on one line, and a tap opening
// the chat over the tab bar from the tab the page is in. It reads its own
// summary: a skeleton while it loads, its heading alone when it can't,
// and it never stands in the page's way.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_line_words.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/event/event_chat_card.dart';
import 'package:rounds/features/event/whos_coming_card.dart';
import 'package:rounds/features/events/event_start.dart';

import '../../support/app_harness.dart';
import '../../support/router_path.dart';
import 'event_test_kit.dart';

/// [finder] inside the Chat card.
Finder onCard(Finder finder) =>
    find.descendant(of: onEvent(find.byType(EventChatCard)), matching: finder);

/// Friendsgiving, Alex signed in.
(EventWorld, String) friendsgivingWorld() {
  final world = EventWorld(alex);
  return (world, world.friendsgiving());
}

void main() {
  testWidgets('with no messages it says so, with no count', (tester) async {
    final (world, id) = friendsgivingWorld();
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.byType(EventChatCard)), findsOneWidget);
    expect(onCard(find.text(strings.chatCardTitle)), findsOneWidget);
    expect(onCard(find.text(strings.chatCardEmpty)), findsOneWidget);
    expect(onCard(find.bySemanticsLabel(RegExp(r'\d+ new'))), findsNothing);
  });

  testWidgets('the last message reads "Jordan: …", with the coral count of '
      'new messages', (tester) async {
    final (world, id) = friendsgivingWorld();
    world.chat
      ..addText(id, authorId: riley.id, body: 'Who has the folding chairs?')
      ..addText(id, authorId: jordan.id, body: 'anyone doing green beans?');
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      onCard(
        find.text(
          strings.chatCardLast(
            'Jordan',
            'anyone doing green '
                'beans?',
          ),
        ),
      ),
      findsOneWidget,
    );
    expect(onCard(find.text('2')), findsOneWidget);
    expect(
      onCard(find.bySemanticsLabel(RegExp(strings.chatCardNewLabel(2)))),
      findsOneWidget,
    );
  });

  testWidgets('your own last message reads "You: …", on one line', (
    tester,
  ) async {
    final (world, id) = friendsgivingWorld();
    world.chat.addText(
      id,
      authorId: alex.id,
      body: 'I can.\nPick you up at 4:30.',
    );
    world.chat.readAt[id] = noonInCentral;
    await world.pump(tester);
    await openEvent(tester, id);

    final line = strings.chatCardLast(
      strings.chatYou,
      'I can. Pick you up '
      'at 4:30.',
    );
    expect(onCard(find.text(line)), findsOneWidget);
    expect(tester.widget<Text>(onCard(find.text(line))).maxLines, 1);
    // Your own message isn't new to you.
    expect(onCard(find.bySemanticsLabel(RegExp(r'\d+ new'))), findsNothing);
  });

  testWidgets('a friend who left reads as someone who left', (tester) async {
    final world = EventWorld(alex, members: [sam, jordan, alex]);
    final id = world.friendsgiving();
    world.chat.addText(id, authorId: casey.id, body: 'See you all there');
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      onCard(
        find.text(
          strings.chatCardLast(
            strings.santaSomeoneWhoLeft,
            'See you all there',
          ),
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a grey line as the last message reads its own words', (
    tester,
  ) async {
    final (world, id) = friendsgivingWorld();
    final line = ChatLineEdited(
      actorId: jordan.id,
      actorName: 'Jordan',
      time: true,
      place: false,
      start: StartsAt(
        zone.momentAt(const CalendarDay(2026, 11, 28), const ClockTime(17, 0)),
      ),
      placeName: 'Jordan’s place',
    );
    world.chat.addLine(id, line);
    await world.pump(tester);
    await openEvent(tester, id);

    final words = strings.chatLineText(
      line,
      zone,
      viewerId: alex.id,
      twentyFourHour: false,
    );
    expect(words, contains('Jordan moved the time to'));
    expect(onCard(find.text(words)), findsOneWidget);
  });

  testWidgets('while it loads its line is a skeleton, after the quiet wait, '
      'and the page shows', (tester) async {
    final (world, id) = friendsgivingWorld();
    world.chat.hold = Completer<void>();
    await world.pump(tester);
    await openEvent(tester, id, settle: false);
    await tester.pump(LoadingTiming.quietFor);
    await tester.pump(AppDurations.durationBase);

    expect(onEvent(find.byType(WhosComingCard)), findsOneWidget);
    expect(onCard(find.text(strings.chatCardTitle)), findsOneWidget);
    expect(onCard(find.byType(SkeletonText)), findsOneWidget);
    expect(
      tester
          .widget<Visibility>(
            onCard(
              find.ancestor(
                of: find.byType(SkeletonText),
                matching: find.byType(Visibility),
              ),
            ).first,
          )
          .visible,
      isTrue,
    );
    expect(onCard(find.text(strings.chatCardEmpty)), findsNothing);

    world.chat.hold!.complete();
    await tester.pumpAndSettle();
    expect(onCard(find.byType(SkeletonText)), findsNothing);
    expect(onCard(find.text(strings.chatCardEmpty)), findsOneWidget);
  });

  testWidgets('when it can\'t load, the card keeps its heading alone, the '
      'page stands, and the card still opens the chat', (tester) async {
    final (world, id) = friendsgivingWorld();
    world.chat.summaryFailure = const ChatFailure(ChatFailureKind.offline);
    await world.pump(tester);
    await openEvent(tester, id);

    expect(onEvent(find.byType(WhosComingCard)), findsOneWidget);
    expect(onCard(find.text(strings.chatCardTitle)), findsOneWidget);
    expect(onCard(find.byType(SkeletonText)), findsNothing);
    expect(onCard(find.text(strings.chatCardEmpty)), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(onEvent(find.byType(EventChatCard)));
    await tester.tap(onEvent(find.byType(EventChatCard)));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  for (final (tab, root) in [
    ('Events', AppRoutes.events),
    ('Home', AppRoutes.home),
  ]) {
    testWidgets('a tap opens the chat from $tab, over the tab bar; back '
        'reads the card again', (tester) async {
      final (world, id) = friendsgivingWorld();
      world.chat.addText(id, authorId: jordan.id, body: 'Bring a chair');
      await world.pump(tester);
      await openEvent(tester, id, tab: root);
      expect(onCard(find.text('1')), findsOneWidget);
      final reads = world.chat.summaryReads;

      await tester.ensureVisible(onEvent(find.byType(EventChatCard)));
      await tester.tap(onEvent(find.byType(EventChatCard)));
      await tester.pumpAndSettle();
      expect(routerPath(tester), AppRoutes.chatOn(root, id));
      expect(
        tester.widget<ChatScreen>(find.byType(ChatScreen)).room,
        ChatRoom.event(id),
      );
      expect(find.byType(AppTabBar).hitTestable(), findsNothing);

      // Read in the chat.
      world.chat.readAt[id] = world.clock.now().toUtc();
      GoRouter.of(tester.element(find.byType(ChatScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.byType(ChatScreen), findsNothing);
      expect(world.chat.summaryReads, greaterThan(reads));
      expect(onCard(find.bySemanticsLabel(RegExp(r'\d+ new'))), findsNothing);
      expect(
        onCard(find.text(strings.chatCardLast('Jordan', 'Bring a chair'))),
        findsOneWidget,
      );
    });
  }

  testWidgets('a cancelled event keeps its card, and it still opens the '
      'chat', (tester) async {
    final world = EventWorld(alex);
    final id = world.friendsgiving(cancelled: true);
    world.chat.addLine(
      id,
      ChatLineCancelled(actorId: jordan.id, actorName: 'Jordan'),
    );
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      onCard(find.text(strings.chatLineCancelled('Jordan'))),
      findsOneWidget,
    );
    await tester.ensureVisible(onEvent(find.byType(EventChatCard)));
    await tester.tap(onEvent(find.byType(EventChatCard)));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);
  });

  testWidgets('an open poll has the card where an event has it, last', (
    tester,
  ) async {
    final world = EventWorld(alex);
    final id = world.events.addPoll(
      groupId: world.groupId,
      creatorId: sam.id,
      title: 'Game night',
      days: const [CalendarDay(2026, 12, 4), CalendarDay(2026, 12, 5)],
    );
    world.chat.addText(id, authorId: sam.id, body: 'Friday works best');
    await world.pump(tester);
    await openEvent(tester, id);

    expect(
      onCard(find.text(strings.chatCardLast('Sam', 'Friday works best'))),
      findsOneWidget,
    );
  });

  testWidgets('while the page shows, a new message updates the count and '
      'the last line, with no pull down', (tester) async {
    final (world, id) = friendsgivingWorld();
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onCard(find.text(strings.chatCardEmpty)), findsOneWidget);
    expect(world.chat.listening, contains(id));

    world.chat.addText(id, authorId: jordan.id, body: 'On my way');
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(
      onCard(find.text(strings.chatCardLast('Jordan', 'On my way'))),
      findsOneWidget,
    );
    expect(onCard(find.text('1')), findsOneWidget);

    world.chat.addText(id, authorId: riley.id, body: 'Bringing pie');
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(
      onCard(find.text(strings.chatCardLast('Riley', 'Bringing pie'))),
      findsOneWidget,
    );
    expect(onCard(find.text('2')), findsOneWidget);
  });

  testWidgets('a live re-read that fails keeps what showed, quietly', (
    tester,
  ) async {
    final (world, id) = friendsgivingWorld();
    world.chat.addText(id, authorId: jordan.id, body: 'On my way');
    await world.pump(tester);
    await openEvent(tester, id);
    final line = strings.chatCardLast('Jordan', 'On my way');
    expect(onCard(find.text(line)), findsOneWidget);

    world.chat.summaryFailure = const ChatFailure(ChatFailureKind.offline);
    world.chat.announce(id);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(onCard(find.text(line)), findsOneWidget);
    expect(onCard(find.text('1')), findsOneWidget);
  });

  testWidgets('a message heard for another event leaves the card alone', (
    tester,
  ) async {
    final (world, id) = friendsgivingWorld();
    await world.pump(tester);
    await openEvent(tester, id);
    final reads = world.chat.summaryReads;

    world.chat.announce('another-event');
    await tester.pumpAndSettle();
    expect(world.chat.summaryReads, reads);
  });

  testWidgets('a pull down reads the card again', (tester) async {
    final (world, id) = friendsgivingWorld();
    await world.pump(tester);
    await openEvent(tester, id);
    expect(onCard(find.text(strings.chatCardEmpty)), findsOneWidget);

    world.chat.addText(id, authorId: jordan.id, body: 'On my way');
    await pullDown(tester);
    await tester.pumpAndSettle();
    expect(
      onCard(find.text(strings.chatCardLast('Jordan', 'On my way'))),
      findsOneWidget,
    );
  });
}
