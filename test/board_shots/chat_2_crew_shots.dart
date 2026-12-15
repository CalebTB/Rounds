// Chat piece 2 · The crew chat: The Usuals' crew chat as Casey reads it
// (the card board's "You"), its card on the Crew tab, the chat with
// nothing yet, and its row in the bell. The boards' Tess and Priya are
// Riley and Morgan here, as the fakes have only the seven test people.
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';

import '../features/chat/chat_test_kit.dart'
    show ChatWorld, alex, central, jordan, riley, sam;
import '../features/chat/crew_chat_kit.dart';
import '../features/crew/crew_test_kit.dart' show openCrew;
import 'board_shot.dart';
import 'sprint_06_inbox_shots.dart' show openBoardInbox;

final _casey = testPeople[4];
final _morgan = testPeople[5];

/// The Usuals' crew chat as the boards have it: Sam, Alex and Casey on
/// Tuesday, Casey's offer loved by three; today Riley, Morgan and Jordan,
/// Morgan's answer liked by two, Casey among them, at a quarter to one.
/// Read up to Tuesday for the card's count, or, with [readAll], all of it,
/// as the chat's board draws no "New" line.
ChatWorld _crewThread({bool readAll = false}) {
  final world = ChatWorld(_casey);
  world.clock.current = central(11, 28, 12, 45);
  world.sayInCrew(
    sam,
    'Anyone watching the game Sunday?',
    central(11, 24, 19, 14),
  );
  world.sayInCrew(alex, 'Only if there are wings.', central(11, 24, 19, 20));
  final host = world.sayInCrew(
    _casey,
    'I’ll host if people want.',
    central(11, 24, 19, 31),
  );
  world.chat.readAt[world.crewChatKey] = readAll
      ? central(11, 28, 12, 41)
      : central(11, 24, 19, 31);
  world.sayInCrew(
    riley,
    'Lake day before it gets cold?',
    central(11, 28, 12, 22),
  );
  final inForThat = world.sayInCrew(
    _morgan,
    'I’m in for that.',
    central(11, 28, 12, 40),
  );
  world.sayInCrew(jordan, 'Saturday works for me.', central(11, 28, 12, 41));
  for (final person in [sam, alex, jordan]) {
    world.chat.addReaction(host.id, person.id, ChatReaction.love);
  }
  for (final person in [_casey, riley]) {
    world.chat.addReaction(inForThat.id, person.id, ChatReaction.like);
  }
  return world;
}

final chat2CrewShots = [
  BoardShot(
    board: 'V2CrewChatCard',
    dark: 'DarkV2CrewChatCard',
    open: (tester) async {
      await _crewThread().pump(tester);
      await openCrew(tester);
    },
  ),
  BoardShot(
    board: 'V2CrewChat',
    dark: 'DarkV2CrewChat',
    open: (tester) => _crewThread(readAll: true).openCrewChat(tester),
  ),
  BoardShot(
    board: 'V2CrewChatEmpty',
    dark: 'DarkV2CrewChatEmpty',
    open: (tester) {
      // The board draws the faces at rest, where Reduce Motion keeps them.
      reduceMotion(tester);
      return ChatWorld(_casey).openCrewChat(tester);
    },
  ),
  BoardShot(
    board: 'V2CrewChatBell',
    dark: 'DarkV2CrewChatBell',
    open: (tester) => openBoardInbox(tester, groups: true, crewChat: true),
  ),
];
