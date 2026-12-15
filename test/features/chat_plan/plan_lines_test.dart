// Chat piece 4, Part B: the grey lines under messages that made something
// (Done when 7, V2ChatMadeLines) and Motion 45's landing.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat_plan/made_line_land.dart';
import 'package:rounds/features/chat_plan/made_line_text.dart';
import 'package:rounds/features/chat_plan/plan_landings.dart';
import 'package:rounds/features/event/event_screen.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/event/event_when_words.dart';
import 'package:rounds/features/money/money_words.dart';

import '../../support/app_harness.dart';
import '../../support/fake_chat_cards_repository.dart';
import '../chat/chat_hold_kit.dart' show holdItem, holdOn;
import 'plan_hold_kit.dart';

/// The whole line as it reads, link and all.
Finder _line(String words) => find.text(words, findRichText: true);

/// Friendsgiving's chat with a line under each message that made
/// something, as V2ChatMadeLines has them. No card is read, so the event
/// and the poll keep their grey lines, as when piece 5's card can't be
/// read; their cards are piece 5's (`live_card_test.dart`).
PlanWorld _madeLines() {
  final plans = PlanWorld();
  final world = plans.world;
  world.chatCards = FakeChatCardsRepository();
  final chipsSaid = plans.say(sam, chips, 11, 40);
  plans.bring.slots.add(
    plans.bring.slot('bring-chips', 'Chips', minute: 1, claimedBy: sam.id),
  );
  plans.line(
    chipsSaid,
    ChatMade.bring,
    'bring-chips',
    sam,
    hour: 11,
    minute: 41,
  );

  final paidSaid = plans.say(jordan, paid, 11, 50);
  plans.cost('cost-ice', jordan, 4000, 'ice and drinks');
  plans.line(paidSaid, ChatMade.cost, 'cost-ice', jordan, hour: 11, minute: 51);

  final lunchSaid = plans.say(alex, leftovers, 12, 0);
  final lunch = world.events.addEvent(
    id: 'leftovers-lunch',
    groupId: world.groupId,
    creatorId: alex.id,
    title: 'Leftovers lunch',
    start: StartsAt(central(11, 29, 13)),
    dayZone: zone,
  );
  plans.line(lunchSaid, ChatMade.event, lunch, alex, hour: 12, minute: 1);

  final gameSaid = plans.say(riley, gameNight, 12, 10);
  final game = world.events.addEvent(
    id: 'game-night',
    groupId: world.groupId,
    creatorId: riley.id,
    title: 'Game night',
    start: StartsAt(central(12, 5, 19)),
    dayZone: zone,
  );
  plans.line(gameSaid, ChatMade.poll, game, riley, hour: 12, minute: 11);
  return plans;
}

void main() {
  group('Done when 7: each line names what was made', () {
    testWidgets('a bring item, a cost, an event and a poll', (tester) async {
      final plans = _madeLines();
      await plans.world.open(tester, plans.eventId);

      expect(_line(strings.chatMadeBring(strings.chatYou, 'chips')), findsOne);
      expect(
        _line(
          strings.chatMadeCost(
            jordan.firstName,
            strings.chatMadeCostWhat(strings.amount(4000), 'ice and drinks'),
            8,
          ),
        ),
        findsOne,
      );
      expect(
        _line(
          strings.chatMadeEvent(
            alex.firstName,
            'Leftovers lunch',
            strings.chatMadeWhenSoon(
              DateTime(2026, 11, 29, 13),
              strings.eventClockTime(
                DateTime(2026, 11, 29, 13),
                twentyFourHour: false,
              ),
            ),
          ),
        ),
        findsOne,
      );
      expect(
        _line(strings.chatMadePoll(riley.firstName, 'Game night')),
        findsOne,
      );
    });

    testWidgets('a line whose thing is gone names nothing and opens nothing', (
      tester,
    ) async {
      final plans = PlanWorld();
      final said = plans.say(jordan, paid, 11, 50);
      plans.line(
        said,
        ChatMade.cost,
        'cost-gone',
        jordan,
        hour: 11,
        minute: 51,
      );
      await plans.world.open(tester, plans.eventId);

      expect(_line(strings.chatMadeCostNone(jordan.firstName)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MadeLineText),
          matching: find.byType(GestureDetector),
        ),
        findsNothing,
      );
    });

    testWidgets("an event's line opens the event", (tester) async {
      final plans = _madeLines();
      await plans.world.open(tester, plans.eventId);

      await tester.tap(
        _line(strings.chatMadePoll(riley.firstName, 'Game night')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(EventScreen), findsOneWidget);
      expect(find.text('Game night'), findsWidgets);
    });
  });

  group('Motion 45: the plan lands', () {
    testWidgets('your new line rises in once, under its message', (
      tester,
    ) async {
      final plans = PlanWorld();
      plans.say(sam, chips, 11, 40);
      await plans.world.open(tester, plans.eventId);
      await holdOn(tester, chips);
      await tester.tap(holdItem(strings.chatPlanBring));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings.chatBringAdd('chips')));
      final landing = find.descendant(
        of: find.byType(MadeLineLand),
        matching: find.byType(Opacity),
      );
      final seen = <double>[];
      for (var frame = 0; frame < 60; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
        if (landing.evaluate().isNotEmpty) {
          seen.add(tester.widget<Opacity>(landing.first).opacity);
        }
      }
      expect(seen.where((opacity) => opacity < 1), isNotEmpty);

      await tester.pumpAndSettle();
      expect(tester.widget<Opacity>(landing.first).opacity, 1);
      final landings = ProviderScope.containerOf(
        tester.element(find.byType(MadeLineText)),
      ).read(planLandingsProvider);
      final sourceId = plans.plan.brings.single.messageId;
      expect(landings.takeLine(sourceId), isFalse, reason: 'it lands once');
      expect(landings.takeGlow(sourceId), isFalse, reason: 'it glows once');
    });

    testWidgets("a line that was already there doesn't move", (tester) async {
      final plans = _madeLines();
      await plans.world.open(tester, plans.eventId, settle: false);
      await tester.pump();

      for (final opacity in tester.widgetList<Opacity>(
        find.descendant(
          of: find.byType(MadeLineLand),
          matching: find.byType(Opacity),
        ),
      )) {
        expect(opacity.opacity, 1);
      }
    });
  });
}
