// Chat piece 4 · The hold menu's plans (Part B): Friendsgiving's chat held
// on Sam's "I’ll bring chips" with its plan group, the Add to the bring
// list sheet filled in from it, and the grey lines under messages that
// made something. The boards' Dana, Priya and second Sam are Riley, Casey
// and Alex here, as the fakes have only the seven test people, and Sam
// reads the chat as its "You".
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/events/event_start.dart';

import '../features/chat/chat_hold_kit.dart' show holdItem, holdOn;
import '../features/chat_plan/plan_hold_kit.dart';
import '../support/app_harness.dart' show strings;
import '../support/fake_chat_cards_repository.dart';
import 'board_shot.dart';

final _casey = testPeople[4];

/// The chat up to Alex's "Leftovers lunch Sunday at 1?", as
/// V2ChatHoldPlan and V2BringFromChat have it.
Future<PlanWorld> _openHeld(WidgetTester tester) async {
  final plans = PlanWorld()
    ..say(jordan, snacks, 11, 40)
    ..say(sam, chips, 11, 42)
    ..say(alex, leftovers, 11, 45);
  await plans.world.open(tester, plans.eventId);
  await holdOn(tester, chips);
  return plans;
}

/// V2ChatMadeLines' chat: a line under each message that made something.
/// No card is read, so the event and the poll keep their grey lines as
/// the board draws them; piece 5's cards have boards of their own.
Future<void> _openLines(WidgetTester tester) async {
  final plans = PlanWorld();
  final world = plans.world;
  world.chatCards = FakeChatCardsRepository();
  world.clock.current = central(11, 28, 12, 40);

  final chipsSaid = plans.say(sam, chips, 11, 42);
  plans.bring.slots.add(
    plans.bring.slot('bring-chips', 'Chips', minute: 1, claimedBy: sam.id),
  );
  plans.line(
    chipsSaid,
    ChatMade.bring,
    'bring-chips',
    sam,
    hour: 11,
    minute: 43,
  );

  final paidSaid = plans.say(riley, paid, 12, 5);
  plans.cost('cost-ice', riley, 4000, 'ice and drinks');
  plans.line(paidSaid, ChatMade.cost, 'cost-ice', riley, hour: 12, minute: 6);

  final lunchSaid = plans.say(alex, leftovers, 12, 20);
  final lunch = world.events.addEvent(
    id: 'leftovers-lunch',
    groupId: world.groupId,
    creatorId: alex.id,
    title: 'Leftovers lunch',
    start: StartsAt(central(11, 29, 13)),
    dayZone: zone,
  );
  plans.line(lunchSaid, ChatMade.event, lunch, alex, hour: 12, minute: 21);

  final gameSaid = plans.say(_casey, gameNight, 12, 31);
  final game = world.events.addEvent(
    id: 'game-night',
    groupId: world.groupId,
    creatorId: _casey.id,
    title: 'Game night',
    start: StartsAt(central(12, 5, 19)),
    dayZone: zone,
  );
  plans.line(gameSaid, ChatMade.poll, game, _casey, hour: 12, minute: 32);

  world.chat.readAt[plans.room.storageKey] = central(11, 28, 12, 33);
  await world.open(tester, plans.eventId);
}

final chat4PlanShots = [
  BoardShot(
    board: 'V2ChatHoldPlan',
    dark: 'DarkV2ChatHoldPlan',
    open: (tester) async => _openHeld(tester),
  ),
  BoardShot(
    board: 'V2BringFromChat',
    dark: 'DarkV2BringFromChat',
    open: (tester) async {
      await _openHeld(tester);
      await tester.tap(holdItem(strings.chatPlanBring));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2ChatMadeLines',
    dark: 'DarkV2ChatMadeLines',
    open: _openLines,
  ),
];
