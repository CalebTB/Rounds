// Chat piece 5 · Live cards (Part B): an event made from a message as its
// card in the crew chat, a date poll as its card, both dimmed once their
// plan is gone, and the line an older phone shows for a kind it doesn't
// know. The boards' Tess and Dana are Riley and Morgan here, as the fakes
// have only the seven test people, so every count is out of seven, not
// the boards' nine. Each golden is its board's first state: Casey hasn't
// answered or voted yet.
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../features/chat/chat_test_kit.dart'
    show ChatWorld, alex, central, jordan, riley, sam, zone;
import '../features/chat/crew_chat_kit.dart';
import '../features/headcount/headcount_kit.dart' show casey, morgan;
import 'board_shot.dart';

final _taylor = testPeople[6];

/// [made]'s line under [source], [maker]'s, a couple of minutes on.
void _madeFrom(
  ChatWorld world,
  ChatRoom room,
  ChatMessage source,
  ChatMade made,
  String madeId,
  DateTime at,
) => world.chat.addLine(
  room.storageKey,
  ChatLineMade(
    actorId: source.authorId!,
    actorName: null,
    made: made,
    sourceId: source.id,
    madeId: madeId,
  ),
  sentAt: at,
);

/// Sam's Leftovers lunch, Sun, Nov 29 at 1 PM at Sam's place: Sam, Jordan,
/// Morgan and Riley Going, Alex Maybe.
String _leftovers(ChatWorld world, {bool cancelled = false}) {
  final id = world.events.addEvent(
    id: 'leftovers',
    groupId: world.groupId,
    creatorId: sam.id,
    title: 'Leftovers lunch',
    start: StartsAt(
      zone.momentAt(const CalendarDay(2026, 11, 29), const ClockTime(13, 0)),
    ),
    placeName: 'Sam’s place',
    dayZone: zone,
    cancelled: cancelled,
  );
  for (final person in [riley, morgan, jordan, sam]) {
    world.events.putAnswer(id, person.id, RsvpResponse.going);
  }
  world.events.putAnswer(id, alex.id, RsvpResponse.maybe);
  return id;
}

/// Morgan's Game night poll, Fri, Dec 4 or Sat, Dec 5 at 7 PM.
String _gameNight(ChatWorld world) {
  final id = world.events.addPoll(
    id: 'game-night',
    groupId: world.groupId,
    creatorId: morgan.id,
    title: 'Game night',
    days: const [CalendarDay(2026, 12, 4), CalendarDay(2026, 12, 5)],
    time: const ClockTime(19, 0),
    dayZone: zone,
  );
  for (final person in [jordan, riley]) {
    world.events.putVote(id, '$id-day-1', person.id, available: true);
  }
  for (final person in [jordan, riley, sam]) {
    world.events.putVote(id, '$id-day-2', person.id, available: true);
  }
  world.events.putVote(id, '$id-day-1', sam.id, available: false);
  return id;
}

ChatWorld _crew({required String earlier, required DateTime now}) {
  final world = ChatWorld(casey);
  world.clock.current = now;
  world.sayInCrew(riley, earlier, central(11, 28, 12, 10));
  return world;
}

/// A message of a kind this build doesn't know, as a newer phone's card
/// reads to an older one: "Update Rounds to see this".
void _unknown(ChatWorld world, String id, DateTime at, String authorId) =>
    world.chat.addMessage(
      ChatMessage(
        id: id,
        room: world.crewRoom,
        authorId: authorId,
        kind: ChatMessageKind.unknown,
        body: '',
        clientId: 'client-$id',
        sentAt: at.toUtc(),
      ),
    );

final chat5CardsShots = [
  BoardShot(
    board: 'V2ChatCardRsvp',
    dark: 'DarkV2ChatCardRsvp',
    open: (tester) async {
      final world = _crew(
        earlier: 'Anyone around Sunday?',
        now: central(11, 28, 12, 24),
      );
      final source = world.sayInCrew(
        sam,
        'Leftovers lunch Sunday at 1?',
        central(11, 28, 12, 20),
      );
      final id = _leftovers(world);
      _madeFrom(
        world,
        world.crewRoom,
        source,
        ChatMade.event,
        id,
        central(11, 28, 12, 22),
      );
      world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 23);
      await world.openCrewChat(tester);
    },
  ),
  BoardShot(
    board: 'V2ChatCardPoll',
    dark: 'DarkV2ChatCardPoll',
    open: (tester) async {
      final world = _crew(
        earlier: 'Anyone around next weekend?',
        now: central(11, 28, 12, 35),
      );
      final source = world.sayInCrew(
        morgan,
        'Game night, Fri or Sat?',
        central(11, 28, 12, 31),
      );
      final id = _gameNight(world);
      _madeFrom(
        world,
        world.crewRoom,
        source,
        ChatMade.poll,
        id,
        central(11, 28, 12, 33),
      );
      world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 34);
      await world.openCrewChat(tester);
    },
  ),
  BoardShot(
    board: 'V2ChatCardGone',
    dark: 'DarkV2ChatCardGone',
    open: (tester) async {
      final world = ChatWorld(casey);
      world.clock.current = central(11, 28, 13, 5);
      final chatId = world.friendsgiving();
      final room = ChatRoom.event(chatId);
      final lunch = world.say(
        chatId,
        sam,
        'Leftovers lunch Sunday at 1?',
        central(11, 28, 12, 20),
      );
      _madeFrom(
        world,
        room,
        lunch,
        ChatMade.event,
        _leftovers(world, cancelled: true),
        central(11, 28, 12, 22),
      );
      final game = world.say(
        chatId,
        morgan,
        'Game night, Fri or Sat?',
        central(11, 28, 12, 31),
      );
      final pollId = _gameNight(world);
      _madeFrom(
        world,
        room,
        game,
        ChatMade.poll,
        pollId,
        central(11, 28, 12, 33),
      );
      await world.events.cancelAs(pollId, morgan.id);
      world.say(
        chatId,
        jordan,
        'No worries, next time.',
        central(11, 28, 13, 2),
      );
      world.chat.readAt[chatId] = central(11, 28, 13, 3);
      await world.open(tester, chatId);
    },
  ),
  BoardShot(
    board: 'V2ChatCardOld',
    dark: 'DarkV2ChatCardOld',
    open: (tester) async {
      final world = _crew(
        earlier: 'Anyone around Sunday?',
        now: central(11, 28, 12, 38),
      );
      world.sayInCrew(
        sam,
        'Leftovers lunch Sunday at 1?',
        central(11, 28, 12, 20),
      );
      _unknown(world, 'card-1', central(11, 28, 12, 22), sam.id);
      world.sayInCrew(
        morgan,
        'Game night, Fri or Sat?',
        central(11, 28, 12, 31),
      );
      _unknown(world, 'card-2', central(11, 28, 12, 33), morgan.id);
      world.sayInCrew(_taylor, 'Both work for me', central(11, 28, 12, 36));
      world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 37);
      await world.openCrewChat(tester);
    },
  ),
];
