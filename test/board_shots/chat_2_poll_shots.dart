// Chat piece 2 · Polls (Part E): Friendsgiving's chat as Casey reads it,
// with Morgan's green beans, Jordan's answer and Casey's pie, then New
// poll filled in with "Which pie?", and the poll Casey sent in the chat.
// The boards' Priya is Morgan here, as the fakes have only the seven test
// people, so "6 of 12 voted" is out of seven.
//
// V2ChatAddMenu has two states, the event chat's (Poll alone) and the crew
// chat's. Its golden is the crew chat's (Part D's shots); the event chat's
// menu is checked by the widget tests in test/features/chat_poll/, and its
// + shows on both goldens here.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';

import '../features/chat/chat_test_kit.dart'
    show ChatWorld, alex, central, jordan, riley, sam;
import '../features/chat_poll/chat_poll_kit.dart'
    show casey, fillPoll, morgan, openNewPoll, pies, whichPie;
import 'board_shot.dart';

final _taylor = testPeople[6];

/// Friendsgiving's chat at ten to one on Nov 28: Morgan's green beans,
/// Jordan's answer and Casey's pie, all read. Returns the world and the
/// event's id.
({ChatWorld world, String id}) _thread() {
  final world = ChatWorld(casey);
  world.clock.current = central(11, 28, 12, 51);
  final id = world.friendsgiving();
  world.say(id, morgan, 'anyone doing green beans?', central(11, 28, 12, 40));
  world.say(
    id,
    jordan,
    'Not yet. Doors at 5, food around 6.',
    central(11, 28, 12, 44),
  );
  world.say(id, casey, 'I’ve got pie. Vote below', central(11, 28, 12, 49));
  world.chat.readAt[id] = central(11, 28, 12, 50);
  return (world: world, id: id);
}

final chat2PollShots = [
  BoardShot(
    board: 'V2PollAsk',
    dark: 'DarkV2PollAsk',
    open: (tester) async {
      final (:world, :id) = _thread();
      await world.open(tester, id);
      await openNewPoll(tester);
      await fillPoll(tester, whichPie, pies);
      // The board draws the question focused.
      await tester.tap(find.text(whichPie));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2PollCard',
    dark: 'DarkV2PollCard',
    open: (tester) async {
      final (:world, :id) = _thread();
      world.chatPolls.add(
        room: ChatRoom.event(id),
        askerId: casey.id,
        question: whichPie,
        choices: pies,
        sentAt: central(11, 28, 12, 50),
        id: 'p1',
        voted: {
          'Pumpkin': [morgan.id, jordan.id, riley.id, _taylor.id],
          'Pecan': [alex.id, sam.id],
        },
      );
      world.chat.readAt[id] = central(11, 28, 12, 50);
      await world.open(tester, id);
    },
  ),
];
