// Chat piece 5, Part B: the live cards in a chat (Done when 1 to 4, 6 and
// 8). An event made from a message shows as the event card with its day,
// time, place and counts, and answers from the card; a date poll shows as
// its card and votes; a friend's answer or vote lands live; a pick turns
// the poll card into the event card; a cancel or a deleted poll dims it,
// with nothing to tap; and anything without a card, or an event the reader
// can't see, keeps the grey line.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/widgets/top_bar/top_bar_back.dart';
import 'package:rounds/core/widgets/widgets.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_screen.dart';
import 'package:rounds/features/chat_cards/event_live_card.dart';
import 'package:rounds/features/chat_cards/gone_live_card.dart';
import 'package:rounds/features/chat_cards/live_card.dart';
import 'package:rounds/features/chat_cards/poll_live_card.dart';
import 'package:rounds/features/chat_plan/made_line_text.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/events_failure.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../../support/router_path.dart';
import '../chat/chat_test_kit.dart';
import '../chat/crew_chat_kit.dart';
import '../headcount/headcount_kit.dart' show casey;
import 'live_card_kit.dart';

void main() {
  group('the event card (V2ChatCardRsvp)', () {
    testWidgets('shows who made it, the name, day, time, place and counts '
        '(Done when 1)', (tester) async {
      final world = cardWorld()
        ..makeLakeDay(
          answered: {
            jordan: RsvpResponse.going,
            sam: RsvpResponse.going,
            alex: RsvpResponse.maybe,
          },
        );
      await world.openCrewChat(tester);

      expect(inChat(find.byType(EventLiveCard)), findsOneWidget);
      expect(
        inChat(find.text('Jordan made an event · 11:44 AM')),
        findsOneWidget,
      );
      expect(inChat(find.text(lakeDay)), findsOneWidget);
      expect(
        inChat(find.text('Sat, Dec 19 · 6 PM · Sam’s place')),
        findsOneWidget,
      );
      expect(inChat(find.text('2 going · 1 maybe')), findsOneWidget);
      expect(pickedAnswer(tester), isNull);
      expect(inChat(find.bySemanticsLabel('Open $lakeDay')), findsOneWidget);
    });

    testWidgets('answering on the card answers the event, and an answer '
        'made elsewhere shows on the card (Done when 1)', (tester) async {
      final world = cardWorld();
      final id = world.makeLakeDay();
      await world.openCrewChat(tester);
      expect(inChat(find.text('No answers yet')), findsOneWidget);

      await tapCard(tester, 'Going');
      expect(world.events.detailOf(id)!.answerOf(casey.id), RsvpResponse.going);
      expect(pickedAnswer(tester), RsvpResponse.going);
      expect(inChat(find.text('1 going')), findsOneWidget);

      // The event page writes the same answer; the card hears it.
      world.events.answerLive(id, casey.id, RsvpResponse.maybe);
      await land(tester);
      expect(pickedAnswer(tester), RsvpResponse.maybe);
      expect(inChat(find.text('0 going · 1 maybe')), findsOneWidget);
    });

    testWidgets('a friend\'s answer lands live, its face dropping in '
        '(Done when 3)', (tester) async {
      final world = cardWorld();
      final id = world.makeLakeDay(answered: {jordan: RsvpResponse.going});
      await world.openCrewChat(tester);
      expect(inChat(find.text('1 going')), findsOneWidget);

      world.events.answerLive(id, sam.id, RsvpResponse.going);
      await land(tester);
      expect(inChat(find.text('2 going')), findsOneWidget);
      final faces = tester.widget<ChatCardFaces>(
        inChat(find.byType(ChatCardFaces)),
      );
      expect(faces.people.map((face) => face.id), [sam.id, jordan.id]);
    });

    testWidgets('an answer that doesn\'t save goes back, with a toast', (
      tester,
    ) async {
      final world = cardWorld();
      final id = world.makeLakeDay();
      world.events.answerFailure = const EventsFailure(
        EventsProblem.unreachable,
      );
      await world.openCrewChat(tester);

      await tapCard(tester, 'Going');
      expect(world.events.detailOf(id)!.answerOf(casey.id), isNull);
      expect(pickedAnswer(tester), isNull);
      expect(
        find.text(
          'Couldn’t save your RSVP. Check your connection and try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Open grows the card into the event over the crew chat, '
        'with no tab bar, and Back returns to the chat (Caleb, Dec 15)', (
      tester,
    ) async {
      final world = cardWorld()..makeLakeDay();
      await world.openCrewChat(tester);
      final chat = routerPath(tester);

      await tester.ensureVisible(inChat(find.text('Open')));
      await tester.pumpAndSettle();
      await tester.tap(inChat(find.text('Open')));
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsOneWidget);
      expect(find.byType(AppTabBar), findsNothing);
      expect(find.byType(ChatScreen, skipOffstage: false), findsOneWidget);
      final back = find.descendant(
        of: find.byType(EventScreen),
        matching: find.byType(TopBarBack),
      );
      expect(
        find.descendant(of: back, matching: find.text('Crew chat')),
        findsOneWidget,
      );

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsNothing);
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(routerPath(tester), chat);
      expect(inChat(find.byType(EventLiveCard)), findsOneWidget);
    });

    testWidgets('a cancel dims the card, with nothing to tap (Done when 6)', (
      tester,
    ) async {
      final world = cardWorld();
      final id = world.makeLakeDay();
      await world.openCrewChat(tester);

      await world.events.cancelAs(id, jordan.id);
      world.events.announce(id);
      await land(tester);
      expect(inChat(find.byType(GoneLiveCard)), findsOneWidget);
      expect(inChat(find.byType(EventLiveCard)), findsNothing);
      expect(
        inChat(find.text('Cancelled. Nothing to answer any more.')),
        findsOneWidget,
      );
      expect(inChat(find.text('Going')), findsNothing);
      expect(inChat(find.text('Open')), findsNothing);
      expect(
        find.descendant(
          of: inChat(find.byType(GoneLiveCard)),
          matching: find.byType(Pressable),
        ),
        findsNothing,
      );
    });
  });

  group('the date poll card (V2ChatCardPoll)', () {
    testWidgets('shows its days with their Can counts, and votes '
        '(Done when 2)', (tester) async {
      final world = cardWorld();
      final id = world.startLakePoll();
      await world.openCrewChat(tester);

      expect(inChat(find.byType(PollLiveCard)), findsOneWidget);
      expect(
        inChat(find.text('Jordan started a date poll · 11:44 AM')),
        findsOneWidget,
      );
      expect(inChat(find.text('Which days work for you? · 6 PM')), findsOne);
      expect(inChat(find.text('1 of 7 answered')), findsOneWidget);
      expect(pickedVote(tester, 0), isNull);

      await tapCard(tester, 'Can', day: 0);
      await tapCard(tester, 'Can’t', day: 1);
      final votes = world.events.detailOf(id)!.poll!.votes;
      expect(votes['$id-day-1']![casey.id], isTrue);
      expect(votes['$id-day-2']![casey.id], isFalse);
      expect(pickedVote(tester, 0), isTrue);
      expect(pickedVote(tester, 1), isFalse);
      expect(inChat(find.text('2 of 7 answered')), findsOneWidget);

      // Every day voted: who picks the day.
      await tapCard(tester, 'Can', day: 2);
      expect(
        inChat(find.text('2 of 7 answered · Jordan picks the day')),
        findsOneWidget,
      );
    });

    testWidgets('shows 4 days, then how many more', (tester) async {
      final world = cardWorld()
        ..startLakePoll(
          days: [
            for (var day = 19; day <= 24; day++) CalendarDay(2026, 12, day),
          ],
        );
      await world.openCrewChat(tester);

      expect(inChat(find.byType(AppChoice<bool>)), findsNWidgets(4));
      expect(inChat(find.text('and 2 more days')), findsOneWidget);
    });

    testWidgets('a friend\'s vote lands live (Done when 3)', (tester) async {
      final world = cardWorld();
      final id = world.startLakePoll();
      await world.openCrewChat(tester);

      world.voteLive(id, '$id-day-1', sam);
      await land(tester);
      expect(inChat(find.text('2 of 7 answered')), findsOneWidget);
    });

    testWidgets('a pick turns it into the event card for that day '
        '(Done when 4)', (tester) async {
      final world = cardWorld();
      final id = world.startLakePoll();
      await world.openCrewChat(tester);

      world.events.putPick(id, '$id-day-2');
      world.events.announce(id);
      await land(tester);
      expect(inChat(find.byType(PollLiveCard)), findsNothing);
      expect(inChat(find.byType(EventLiveCard)), findsOneWidget);
      expect(
        inChat(find.text('Jordan started a date poll · 11:44 AM')),
        findsOneWidget,
      );
      expect(inChat(find.text('Sun, Dec 20 · 6 PM')), findsOneWidget);
      expect(inChat(find.text('1 going')), findsOneWidget);
    });

    testWidgets('a deleted poll dims the card (Done when 6)', (tester) async {
      final world = cardWorld();
      final id = world.startLakePoll();
      await world.openCrewChat(tester);

      await world.events.cancelAs(id, jordan.id);
      world.events.announce(id);
      await land(tester);
      expect(inChat(find.byType(GoneLiveCard)), findsOneWidget);
      expect(
        inChat(find.text('Cancelled. Nothing to vote on any more.')),
        findsOneWidget,
      );
      expect(inChat(find.text('Can')), findsNothing);
    });
  });

  group('the grey line stays (Done when 8)', () {
    testWidgets('for an event the reader can\'t see', (tester) async {
      final world = cardWorld()..makeElsewhere(ChatMade.event);
      await world.openCrewChat(tester);

      expect(inChat(find.byType(LiveCard)), findsOneWidget);
      expect(inChat(find.byType(MadeLineText)), findsOneWidget);
      expect(inChat(find.byType(EventLiveCard)), findsNothing);
      expect(inChat(find.text('Secret')), findsNothing);
    });

    testWidgets('when the cards can\'t be read', (tester) async {
      final world = cardWorld()..makeLakeDay();
      final cards = world.liveCards()..failure = Exception('offline');
      await world.openCrewChatWith(tester, cards);

      expect(cards.reads, [
        ['lake'],
      ]);
      expect(inChat(find.byType(MadeLineText)), findsOneWidget);
      expect(inChat(find.byType(EventLiveCard)), findsNothing);
    });

    testWidgets('for a bring list item and a cost', (tester) async {
      final world = cardWorld()..makeElsewhere(ChatMade.bring);
      world.chat.addLine(
        world.crewChatKey,
        ChatLineMade(
          actorId: jordan.id,
          actorName: 'Jordan',
          made: ChatMade.cost,
          sourceId: 'm-elsewhere',
          madeId: 'cost-1',
        ),
        sentAt: central(11, 28, 11, 45),
      );
      await world.openCrewChat(tester);

      expect(inChat(find.byType(LiveCard)), findsNothing);
      expect(inChat(find.byType(MadeLineText)), findsNWidgets(2));
    });
  });
}
