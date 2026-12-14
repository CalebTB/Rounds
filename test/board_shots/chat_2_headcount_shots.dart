// Chat piece 2 · The headcount (Part D): The Usuals' crew chat as Casey
// reads it, with its + menu, the Ask who's free sheet, Morgan's "Lake day
// Saturday?" before and after Casey says In, the New event form filled in
// from it, and the event it became. The boards' Tess and Priya are Riley
// and Morgan here, as the fakes have only the seven test people, so every
// count is out of seven, not the boards' nine.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show EditableText;
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';
import 'package:rounds/features/headcount/headcount.dart';

import '../features/chat/chat_test_kit.dart'
    show ChatWorld, alex, central, inChat, jordan, riley, sam;
import '../features/chat/crew_chat_kit.dart';
import '../features/headcount/headcount_kit.dart'
    show casey, dec19, lakeDay, morgan;
import 'board_shot.dart';

final _taylor = testPeople[6];

/// The Usuals' crew chat at a quarter to one on Nov 28, or on Dec [on]:
/// Riley's lake day, Morgan's answer liked by two, and, with [jordanToo],
/// Jordan's. All of it read.
ChatWorld _crewThread({bool jordanToo = true, int? on}) {
  DateTime at(int hour, int minute) => on == null
      ? central(11, 28, hour, minute)
      : central(12, on, hour, minute);
  final world = ChatWorld(casey);
  world.clock.current = at(12, 45);
  world.sayInCrew(riley, 'Lake day before it gets cold?', at(12, 22));
  final inForThat = world.sayInCrew(morgan, 'I’m in for that.', at(12, 40));
  if (jordanToo) {
    world.sayInCrew(jordan, 'Saturday works for me.', at(12, 41));
  }
  for (final person in [casey, riley]) {
    world.chat.addReaction(inForThat.id, person.id, ChatReaction.like);
  }
  world.chat.readAt[world.crewChatKey] = at(12, 44);
  return world;
}

/// Morgan's headcount at 12:43 PM, for Sat, Dec 19, with Casey's [mine].
ChatWorld _askedThread({HeadcountAnswer? mine}) {
  final world = _crewThread(jordanToo: false);
  world.headcounts.add(
    groupId: world.groupId,
    askerId: morgan.id,
    question: lakeDay,
    sentAt: central(11, 28, 12, 43),
    id: 'h1',
    day: dec19,
    answered: {
      morgan.id: HeadcountAnswer.yes,
      jordan.id: HeadcountAnswer.yes,
      riley.id: HeadcountAnswer.yes,
      if (mine == null) _taylor.id: HeadcountAnswer.yes,
      casey.id: ?mine,
      alex.id: HeadcountAnswer.maybe,
      sam.id: HeadcountAnswer.no,
    },
  );
  world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 44);
  return world;
}

/// Morgan made the headcount "Lake day" at 12:50 PM, its four In people
/// Going, and Riley spoke after.
ChatWorld _madeThread() {
  final world = _askedThread(mine: HeadcountAnswer.yes);
  final made = central(11, 28, 12, 50);
  final eventId = world.events.addEvent(
    id: 'lake-day',
    groupId: world.groupId,
    creatorId: morgan.id,
    title: 'Lake day',
    start: const StartsOn(dec19),
    createdAt: made,
  );
  for (final person in [morgan, jordan, riley, casey]) {
    world.events.putAnswer(eventId, person.id, RsvpResponse.going);
  }
  world.chat
    ..addLine(
      world.crewChatKey,
      ChatLineMadeEvent(
        actorId: morgan.id,
        actorName: morgan.firstName,
        title: 'Lake day',
        eventId: eventId,
        headcountId: 'h1',
      ),
      sentAt: made.toUtc(),
    )
    ..addMessage(
      ChatMessage(
        id: 'event-card-lake-day',
        room: world.crewRoom,
        authorId: morgan.id,
        kind: ChatMessageKind.event,
        body: '',
        clientId: 'event-card-client-lake-day',
        sentAt: made.toUtc(),
        card: ChatEventCard(eventId: eventId, headcountId: 'h1'),
      ),
    );
  world.sayInCrew(riley, 'Bringing the paddleboard.', central(11, 28, 12, 58));
  world.clock.current = central(11, 28, 12, 59);
  world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 58);
  return world;
}

/// Opens the + menu beside the message box.
Future<void> _openAddMenu(WidgetTester tester) async {
  await tester.tap(find.bySemanticsLabel('Add'));
  await tester.pumpAndSettle();
}

/// The crew chat's + menu (V2ChatAddMenu's crew state). The board's other
/// state, the event chat's with only Poll, is Part E's.
final _crewAddMenu = BoardShot(
  board: 'V2ChatAddMenu',
  dark: 'DarkV2ChatAddMenu',
  open: (tester) async {
    await _crewThread().openCrewChat(tester);
    await _openAddMenu(tester);
  },
);

final chat2HeadcountShots = [
  _crewAddMenu,
  BoardShot(
    board: 'V2HeadcountAsk',
    dark: 'DarkV2HeadcountAsk',
    open: (tester) async {
      await _crewThread(jordanToo: false, on: 19).openCrewChat(tester);
      await _openAddMenu(tester);
      await tester.tap(find.text('Ask who’s free'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(EditableText).last, lakeDay);
      await tester.pump();
      // The phone's own day wheels, opening on today, Saturday, Dec 19:
      // Done keeps it.
      await tester.tap(find.text('Add a day'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2HeadcountCard',
    dark: 'DarkV2HeadcountCard',
    open: (tester) => _askedThread().openCrewChat(tester),
  ),
  BoardShot(
    board: 'V2HeadcountHost',
    dark: 'DarkV2HeadcountHost',
    open: (tester) =>
        _askedThread(mine: HeadcountAnswer.yes).openCrewChat(tester),
  ),
  BoardShot(
    board: 'V2CreateFromHeadcount',
    dark: 'DarkV2CreateFromHeadcount',
    open: (tester) async {
      await _askedThread(mine: HeadcountAnswer.yes).openCrewChat(tester);
      final makeEvent = inChat(find.text('Make it an event'));
      await tester.ensureVisible(makeEvent);
      await tester.tap(makeEvent);
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2HeadcountDone',
    dark: 'DarkV2HeadcountDone',
    open: (tester) => _madeThread().openCrewChat(tester),
  ),
];
