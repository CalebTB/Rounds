// Chat piece 6 · Suggestions (Part B, added by the join once piece 5's
// card was in): the crew chat on Sam's phone, with the event Sam made
// from his own message and, under its answers, the host's row: who
// hasn't answered and Nudge (V2ChatCardWaiting's first state, "Host,
// before nudging"). The fakes have only the seven test people, so where
// the board has nine, three of seven haven't answered: Casey, Morgan and
// Taylor. nudges-1's `event_waiting` is a fake until it is in `dev`.
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/core/clock/calendar_day.dart';
import 'package:rounds/core/clock/clock_time.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat_suggest/card_waiting.dart';
import 'package:rounds/features/chat_suggest/card_waiting_providers.dart';
import 'package:rounds/features/events/event_start.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../features/chat/chat_test_kit.dart'
    show ChatWorld, alex, central, jordan, riley, sam, zone;
import '../features/chat/crew_chat_kit.dart';
import '../features/headcount/headcount_kit.dart' show casey, morgan;
import '../support/fake_card_waiting_repository.dart';
import 'board_shot.dart';

final _taylor = testPeople[6];

final chat6WaitingShots = [
  BoardShot(
    board: 'V2ChatCardWaiting',
    dark: 'DarkV2ChatCardWaiting',
    open: (tester) async {
      final world = ChatWorld(sam);
      world.clock.current = central(11, 28, 12, 24);
      world.sayInCrew(riley, 'Anyone around Sunday?', central(11, 28, 12, 10));
      final source = world.sayInCrew(
        sam,
        'Leftovers lunch Sunday at 1?',
        central(11, 28, 12, 20),
      );
      final id = world.events.addEvent(
        id: 'leftovers',
        groupId: world.groupId,
        creatorId: sam.id,
        title: 'Leftovers lunch',
        start: StartsAt(
          zone.momentAt(
            const CalendarDay(2026, 11, 29),
            const ClockTime(13, 0),
          ),
        ),
        placeName: 'Sam’s place',
        dayZone: zone,
      );
      for (final person in [riley, jordan, sam]) {
        world.events.putAnswer(id, person.id, RsvpResponse.going);
      }
      world.events.putAnswer(id, alex.id, RsvpResponse.maybe);
      world.chat.addLine(
        world.crewChatKey,
        ChatLineMade(
          actorId: sam.id,
          actorName: null,
          made: ChatMade.event,
          sourceId: source.id,
          madeId: id,
        ),
        sentAt: central(11, 28, 12, 22),
      );
      world.overrides = [
        cardWaitingRepositoryProvider.overrideWithValue(
          FakeCardWaitingRepository(
            world.clock,
            held: {
              id: CardWaiting(
                people: [
                  for (final person in [casey, morgan, _taylor])
                    CardWaitingPerson(id: person.id, name: person.firstName),
                ],
              ),
            },
          ),
        ),
      ];
      world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 23);
      await world.openCrewChat(tester);
    },
  ),
];
