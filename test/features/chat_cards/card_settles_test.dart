// Motion 51 · A card settles into the chat (Chat piece 7, Part A): a card
// shows with the messages, never the grey line first; one still being read
// holds its size as a skeleton; one scrolled away and back is already
// there; and a new one rises into its room, after the form it was made in.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/core/navigation/app_routes.dart';
import 'package:rounds/core/theme/theme.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/features/chat/chat_arrival.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat_cards/chat_cards_failure.dart';
import 'package:rounds/features/chat_cards/event_live_card.dart';
import 'package:rounds/features/chat_cards/live_card.dart';
import 'package:rounds/features/chat_cards/live_card_skeleton.dart';
import 'package:rounds/features/chat_cards/poll_live_card.dart';
import 'package:rounds/features/chat_plan/made_line_text.dart';
import 'package:rounds/features/chat_plan/plan_landings.dart';
import 'package:rounds/features/event_form/new_event_screen.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/app_harness.dart';
import '../../support/real_font.dart';
import '../chat/chat_test_kit.dart';
import '../chat/chat_thread_kit.dart';
import '../chat/crew_chat_kit.dart';
import '../headcount/headcount_kit.dart' show casey;
import 'live_card_kit.dart';

final _event = inChat(find.byType(EventLiveCard));
final _poll = inChat(find.byType(PollLiveCard));
final _skeleton = inChat(find.byType(LiveCardSkeleton));
final _line = inChat(find.byType(MadeLineText));

/// How the card's row is drawn as it comes in.
({double opacity, double drop, double room}) _arrival(WidgetTester tester) {
  final arrival = find
      .ancestor(
        of: inChat(find.byType(LiveCard)),
        matching: find.byType(ChatArrival),
      )
      .first;
  Finder inside(Type type) =>
      find.descendant(of: arrival, matching: find.byType(type)).first;
  return (
    opacity: tester.widget<Opacity>(inside(Opacity)).opacity,
    drop: tester
        .widget<Transform>(inside(Transform))
        .transform
        .getTranslation()
        .y,
    room: tester.widget<Align>(inside(Align)).heightFactor ?? 1,
  );
}

/// Pumps frame by frame to the first one that shows [finder].
Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var frame = 0; frame < 100; frame++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 16));
  }
  fail('it never showed: $finder');
}

/// Pumps to the first frame that shows the chat, by [words] in it.
Future<void> _untilWords(WidgetTester tester, String words) =>
    _until(tester, inChat(find.text(words)));

/// The crew chat with [before] messages over it and [after] under it.
void _talk(ChatWorld world, {int before = 0, int after = 0}) {
  for (var i = 0; i < before; i++) {
    world.sayInCrew(riley, 'Before $i', central(11, 28, 9, i));
  }
  for (var i = 0; i < after; i++) {
    world.sayInCrew(
      riley,
      'After $i',
      central(11, 28, 11, 45).add(Duration(seconds: 20 * i)),
    );
  }
}

void main() {
  setUpAll(loadRoboto);

  group('opening the chat', () {
    testWidgets('its cards show with the messages, with no grey line first '
        '(Done when 1)', (tester) async {
      final world = cardWorld()
        ..makeLakeDay()
        ..startLakePoll();
      final cards = world.liveCards();
      await world.openCrewChatWith(tester, cards, settle: false);
      await _untilWords(tester, 'Lake day Saturday?');

      expect(_line, findsNothing);
      expect(_skeleton, findsNothing);
      expect(_event, findsOneWidget);
      expect(_poll, findsOneWidget);
      // One read for the page.
      expect(cards.reads, [
        ['lake', 'poll'],
      ]);
      await tester.pumpAndSettle();
      expect(cards.reads, hasLength(1));
    });

    testWidgets('and so do an event chat\'s (Done when 1)', (tester) async {
      final world = cardWorld()..addLake('lake');
      final id = world.friendsgiving();
      final source = world.say(
        id,
        jordan,
        'Lake day Saturday?',
        central(11, 28, 11, 43),
      );
      world.chat.addLine(
        id,
        ChatLineMade(
          actorId: jordan.id,
          actorName: 'Jordan',
          made: ChatMade.event,
          sourceId: source.id,
          madeId: 'lake',
        ),
        sentAt: central(11, 28, 11, 44),
      );
      await world.open(tester, id, settle: false);
      await _untilWords(tester, 'Lake day Saturday?');
      expect(_event, findsOneWidget);
      expect(_line, findsNothing);
      await tester.pumpAndSettle();
    });

    testWidgets('a card still being read after the quiet wait holds its '
        'size as a skeleton, and its words crossfade in with nothing '
        'moving (Done when 1)', (tester) async {
      final world = cardWorld()..makeLakeDay();
      _talk(world, before: 3, after: 2);
      final cards = world.liveCards()..hold = Completer();
      await world.openCrewChatWith(tester, cards, settle: false);
      await _untilWords(tester, 'After 1');
      expect(_skeleton, findsOneWidget);
      expect(_line, findsNothing);
      await tester.pump(const Duration(seconds: 1));

      final above = tester.getTopLeft(inChat(find.text('Before 2')));
      final below = tester.getTopLeft(inChat(find.text('After 0')));
      cards.hold!.complete();
      await tester.pump();
      await tester.pump();
      var half = false;
      for (
        var at = Duration.zero;
        at < AppDurations.durationFast;
        at += AppDurations.durationFast ~/ 5
      ) {
        await tester.pump(AppDurations.durationFast ~/ 5);
        half |= _skeleton.evaluate().isNotEmpty && _event.evaluate().isNotEmpty;
        expect(tester.getTopLeft(inChat(find.text('Before 2'))), above);
        expect(tester.getTopLeft(inChat(find.text('After 0'))), below);
      }
      expect(half, isTrue, reason: 'the words fade in over the skeleton');
      await tester.pumpAndSettle();
      expect(_skeleton, findsNothing);
      expect(tester.getTopLeft(inChat(find.text('Before 2'))), above);
    });

    testWidgets('a date poll with fewer days than its skeleton settles to '
        'its size, not in a jump', (tester) async {
      final world = cardWorld()..startLakePoll(days: const [dec19, dec20]);
      _talk(world, before: 3);
      final cards = world.liveCards()..hold = Completer();
      await world.openCrewChatWith(tester, cards, settle: false);
      await _untilWords(tester, 'Before 2');
      await tester.pump(const Duration(seconds: 1));

      double height() => tester.getSize(inChat(find.byType(LiveCard))).height;
      final held = height();
      cards.hold!.complete();
      await tester.pump();
      await tester.pump();
      expect(height(), closeTo(held, 1));
      await tester.pump(AppDurations.durationFast ~/ 2);
      final between = height();
      await tester.pumpAndSettle();
      expect(between, lessThan(held));
      expect(between, greaterThan(height()));
      expect(height(), tester.getSize(_poll).height);
    });

    testWidgets('cards that can\'t be read show the grey line after the '
        'quiet wait, and are read again with the thread '
        '(Done when 5)', (tester) async {
      final world = cardWorld()..makeLakeDay();
      final cards = world.liveCards()
        ..failure = const ChatCardsFailure('offline');
      await world.openCrewChatWith(tester, cards);
      expect(_line, findsOneWidget);
      expect(_skeleton, findsNothing);

      cards.failure = null;
      world.sayInCrew(riley, 'Anyone?', central(11, 28, 11, 50));
      world.chat.announce(world.crewChatKey);
      await tester.pumpAndSettle();
      expect(_event, findsOneWidget);
      expect(_line, findsNothing);
    });

    testWidgets('the event a headcount became shows with the messages too '
        '(Done when 6)', (tester) async {
      final world = cardWorld()..addLake('lake');
      world.sayInCrew(riley, 'Who is in?', central(11, 28, 11, 40));
      world.headcounts.add(
        groupId: world.groupId,
        askerId: riley.id,
        question: 'Lake day?',
        sentAt: central(11, 28, 11, 42),
        id: 'h1',
        eventId: 'lake',
      );
      world.chat.addMessage(
        ChatMessage(
          id: 'event-card',
          room: world.crewRoom,
          authorId: riley.id,
          kind: ChatMessageKind.event,
          body: '',
          sentAt: central(11, 28, 11, 43),
          card: const ChatEventCard(eventId: 'lake', headcountId: 'h1'),
        ),
      );
      final cards = world.liveCards();
      await world.openCrewChatWith(tester, cards, settle: false);
      await _untilWords(tester, 'Who is in?');
      expect(_event, findsOneWidget);
      expect(cards.reads, [
        ['lake'],
      ]);
      await tester.pumpAndSettle();
      expect(cards.reads, hasLength(1));
    });

    testWidgets('the skeletons hold at the largest text on the smallest '
        'phone', (tester) async {
      final world = cardWorld()
        ..makeLakeDay()
        ..startLakePoll();
      final cards = world.liveCards()..hold = Completer();
      await world.openCrewChatWith(
        tester,
        cards,
        phone: smallestPhone,
        textScale: largestTextScale,
        settle: false,
      );
      await _until(tester, _skeleton);
      expect(tester.takeException(), isNull);
      cards.hold!.complete();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    for (final (name, phone, scale) in [
      ('an everyday phone', everydayPhone, 1.0),
      ('a small phone', smallestPhone, 1.0),
    ]) {
      testWidgets('the skeletons are the cards\' size on $name', (
        tester,
      ) async {
        for (final (make, card) in [
          ((ChatWorld world) => world.makeLakeDay(), _event),
          (
            (ChatWorld world) =>
                world.startLakePoll(days: const [dec19, dec20, dec21, dec22]),
            _poll,
          ),
        ]) {
          final world = cardWorld();
          make(world);
          final cards = world.liveCards()..hold = Completer();
          await world.openCrewChatWith(
            tester,
            cards,
            phone: phone,
            textScale: scale,
            settle: false,
          );
          await _until(tester, _skeleton);
          final held = tester.getSize(_skeleton);
          cards.hold!.complete();
          await tester.pumpAndSettle();
          expect(tester.getSize(card), held);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      });
    }
  });

  group('kept while the chat is open', () {
    testWidgets('scrolled away and back, a card is already there, with no '
        'new read (Done when 2)', (tester) async {
      final world = cardWorld()..makeLakeDay();
      _talk(world, after: 30);
      final cards = world.liveCards();
      await world.openCrewChatWith(tester, cards);
      final position = threadPosition(tester);
      expect(_event, findsNothing, reason: 'it is far above the newest');

      for (var time = 0; time < 2; time++) {
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        position.jumpTo(position.maxScrollExtent);
        await tester.pump();
        expect(_event, findsOneWidget);
        expect(_line, findsNothing);
        expect(_skeleton, findsNothing);
        await tester.pumpAndSettle();
        position.jumpTo(position.minScrollExtent);
        await tester.pumpAndSettle();
        expect(_event, findsNothing);
      }
      expect(cards.reads, hasLength(1));
    });

    testWidgets('a change missed off screen lands with the next read of '
        'the thread', (tester) async {
      final world = cardWorld()..makeLakeDay();
      _talk(world, after: 30);
      final cards = world.liveCards();
      await world.openCrewChatWith(tester, cards);
      world.events.putAnswer('lake', riley.id, RsvpResponse.going);

      world.sayInCrew(jordan, 'So?', central(11, 28, 12, 30));
      world.chat.announce(world.crewChatKey);
      await tester.pumpAndSettle();
      expect(cards.reads, hasLength(2));

      final position = threadPosition(tester);
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      expect(tester.widget<EventLiveCard>(_event).card.answered, 1);
    });

    testWidgets('closing the chat lets the cards go: opened again, they '
        'are read again', (tester) async {
      final world = cardWorld()..makeLakeDay();
      final cards = world.liveCards();
      await world.openCrewChatWith(tester, cards);
      await tester.tap(inChat(find.byType(TopBarBack)));
      await tester.pumpAndSettle();
      await world.openCrewChatAgain(tester);
      expect(cards.reads, hasLength(2));
      expect(_event, findsOneWidget);
    });

    testWidgets('your answer stands while an older read is on its way', (
      tester,
    ) async {
      final world = cardWorld()..makeLakeDay();
      final cards = world.liveCards();
      await world.openCrewChatWith(tester, cards);
      cards.hold = Completer();
      world.events.announce('lake');
      await tester.pump();
      expect(cards.reads, hasLength(2));

      final held = cards.hold!;
      cards.hold = null;
      await tapCard(tester, strings.eventRsvpGoing);
      held.complete();
      await tester.pumpAndSettle();
      expect(pickedAnswer(tester), RsvpResponse.going);
    });
  });

  group('a new card', () {
    testWidgets('from a friend opens its room, then rises into it, with no '
        'grey line (Done when 3)', (tester) async {
      final world = cardWorld();
      _talk(world, before: 12);
      await world.openCrewChatWith(tester, world.liveCards());

      world.makeLakeDay();
      world.chat.announce(world.crewChatKey);
      while (inChat(find.byType(LiveCard)).evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      expect(_line, findsNothing);
      await tester.pump(AppDurations.durationFast ~/ 2);
      final opening = _arrival(tester);
      expect(opening.room, inExclusiveRange(0, 1));
      expect(opening.opacity, 0, reason: 'the room opens first');

      await tester.pump(AppDurations.durationFast);
      final rising = _arrival(tester);
      expect(rising.opacity, inExclusiveRange(0, 1));
      expect(rising.drop, inExclusiveRange(0, AppSpacing.space2));
      expect(rising.room, greaterThan(opening.room));

      await tester.pumpAndSettle();
      expect(_arrival(tester), (opacity: 1.0, drop: 0.0, room: 1.0));
      expect(_event, findsOneWidget);
    });

    testWidgets('with Reduce Motion on takes its room at once and fades in '
        '(Done when 11)', (tester) async {
      reduceMotion(tester);
      final world = cardWorld();
      _talk(world, before: 12);
      await world.openCrewChatWith(tester, world.liveCards());

      world.makeLakeDay();
      world.chat.announce(world.crewChatKey);
      while (inChat(find.byType(LiveCard)).evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 1));
      }
      await tester.pump(AppDurations.durationFast ~/ 2);
      final fading = _arrival(tester);
      expect(fading.room, 1);
      expect(fading.drop, 0);
      expect(fading.opacity, inExclusiveRange(0, 1));
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(_arrival(tester).opacity, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('while you read further up takes its room below the view, '
        'which keeps its place, and counts on the pill (Done when 3)', (
      tester,
    ) async {
      final world = cardWorld();
      _talk(world, before: 40);
      // The message it is made from, with more under it.
      final source = world.sayInCrew(
        jordan,
        'Lake day Saturday?',
        central(11, 28, 11, 30),
        id: 'm-lake',
      );
      _talk(world, after: 2);
      await world.openCrewChatWith(tester, world.liveCards());
      final position = threadPosition(tester);
      for (final up in [120.0, 400.0, 900.0]) {
        position.jumpTo(position.minScrollExtent + up);
        await tester.pumpAndSettle();
        final id = 'lake-${up.round()}';
        world.addLake(id);
        final shown = {
          for (var i = 0; i < 40; i++)
            if (inChat(
              find.text('Before $i'),
            ).hitTestable().evaluate().isNotEmpty)
              i: tester.getTopLeft(inChat(find.text('Before $i'))).dy,
        };
        expect(shown, isNotEmpty);
        world.lineFor(id, sourceId: source.id);
        world.chat.announce(world.crewChatKey);
        for (var frame = 0; frame < 60; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
          for (final MapEntry(key: i, value: top) in shown.entries) {
            expect(
              tester.getTopLeft(inChat(find.text('Before $i'))).dy,
              closeTo(top, 0.5),
              reason: '$up up, frame $frame, Before $i',
            );
          }
        }
        expect(inChat(find.text(strings.chatNewBelow(1))), findsOneWidget);
        position.jumpTo(position.minScrollExtent);
        await tester.pumpAndSettle();
      }
    });

    testWidgets('under a message in view while you read further up pushes '
        'down what is under it, not what is over it', (tester) async {
      final world = cardWorld();
      _talk(world, before: 40);
      final source = world.sayInCrew(
        jordan,
        'Lake day Saturday?',
        central(11, 28, 11, 30),
      );
      _talk(world, after: 20);
      await world.openCrewChatWith(tester, world.liveCards());
      final words = inChat(find.text('Lake day Saturday?'));
      await buildInThread(tester, words);
      await tester.pumpAndSettle();
      final place = tester.getTopLeft(words);
      expect(words.hitTestable(), findsOneWidget);

      world
        ..startLakePoll(days: const [dec19, dec20, dec21, dec22], line: false)
        ..lineFor('poll', sourceId: source.id, made: ChatMade.poll);
      world.chat.announce(world.crewChatKey);
      for (var frame = 0; frame < 60; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getTopLeft(words).dy, closeTo(place.dy, 0.5));
      }
      expect(_poll, findsOneWidget);
    });

    testWidgets('made by you waits for its form to slide away, then lands '
        '(Done when 4)', (tester) async {
      final world = cardWorld();
      _talk(world, before: 12);
      final source = world.sayInCrew(
        casey,
        'Lake day Saturday?',
        central(11, 28, 11, 40),
      );
      await world.openCrewChatWith(tester, world.liveCards());
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ChatScreen)),
      );
      final router = GoRouter.of(tester.element(find.byType(ChatScreen)));
      unawaited(router.push(AppRoutes.newEvent));
      await tester.pumpAndSettle();
      expect(find.byType(NewEventScreen), findsOneWidget);

      // Made: the form slides away as the card comes in under it.
      router.pop();
      await tester.pump();
      world
        ..addLake('lake')
        ..lineFor('lake', sourceId: source.id, by: casey);
      final landings = container.read(planLandingsProvider)..land(source.id);
      world.chat.announce(world.crewChatKey);
      await tester.pump();
      // A row with no room yet isn't on screen, though it is there.
      final built = find.byType(LiveCard, skipOffstage: false);
      var waited = false;
      while (find.byType(NewEventScreen).evaluate().isNotEmpty) {
        waited |= built.evaluate().isNotEmpty;
        expect(inChat(find.byType(LiveCard)), findsNothing);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(waited, isTrue, reason: 'its line came in under the form');
      await _until(tester, inChat(find.byType(LiveCard)));
      await tester.pump(AppDurations.durationFast ~/ 2);
      expect(_arrival(tester).room, inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      expect(_arrival(tester), (opacity: 1.0, drop: 0.0, room: 1.0));
      expect(_event, findsOneWidget);
      expect(_line, findsNothing);
      expect(landings.takeLine(source.id), isFalse, reason: 'the card took it');
      expect(landings.takeGlow(source.id), isFalse, reason: 'it glowed once');
    });
  });
}
