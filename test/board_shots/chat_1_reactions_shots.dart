// Chat piece 1 · Reactions: Friendsgiving's chat as Sam reads it (the
// boards' chat from Sprint 9's shots), held on a friend's message and on
// Sam's own, with reactions on its messages, and Who reacted open.
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';

import '../features/chat/chat_hold_kit.dart' show badgeOf, holdOn;
import '../features/chat/chat_test_kit.dart' show ChatWorld;
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_09_chat_shots.dart' show openBoardChat;

/// The messages the boards hold and react to.
const _ask = 'Can anyone give me a ride from the east side?';
const _own = 'I can. Pick you up at 4:30.';
const _always = 'Always.';
const _beans = 'anyone doing green beans?';

/// The reactions V2ChatReactions draws: Love on Alex's ask; Love from two
/// and Like from one on Sam's answer; Ha ha from twelve, Sam among them,
/// on Jordan's "Always."; Like from three, Sam among them, and Love from
/// one on Casey's question.
void _reactions(ChatWorld world, String eventId) {
  String idOf(String body) =>
      world.chat.messagesIn(eventId).lastWhere((m) => m.body == body).id;
  void give(String body, String personId, ChatReaction reaction) =>
      world.chat.addReaction(idOf(body), personId, reaction);

  give(_ask, riley.id, ChatReaction.love);
  give(_own, jordan.id, ChatReaction.love);
  give(_own, casey.id, ChatReaction.love);
  give(_own, riley.id, ChatReaction.like);
  give(_always, sam.id, ChatReaction.haha);
  for (final person in testPeople.where((person) => person != sam)) {
    give(_always, person.id, ChatReaction.haha);
  }
  for (var i = 0; i < 12 - testPeople.length; i++) {
    give(_always, 'friend-$i', ChatReaction.haha);
  }
  give(_beans, sam.id, ChatReaction.like);
  give(_beans, jordan.id, ChatReaction.like);
  give(_beans, riley.id, ChatReaction.like);
  give(_beans, alex.id, ChatReaction.love);
}

final chat1ReactionsShots = [
  BoardShot(
    board: 'V2ChatHold',
    dark: 'DarkV2ChatHold',
    open: (tester) async {
      await openBoardChat(tester);
      await holdOn(tester, _beans);
    },
  ),
  BoardShot(
    board: 'V2ChatHoldOwn',
    dark: 'DarkV2ChatHoldOwn',
    open: (tester) async {
      await openBoardChat(tester);
      await holdOn(tester, _own);
    },
  ),
  BoardShot(
    board: 'V2ChatReactions',
    dark: 'DarkV2ChatReactions',
    open: (tester) => openBoardChat(tester, before: _reactions),
  ),
  BoardShot(
    board: 'V2ChatWhoReacted',
    dark: 'DarkV2ChatWhoReacted',
    open: (tester) async {
      await openBoardChat(tester, before: _reactions);
      await tester.tap(badgeOf(_beans, ChatReaction.like));
      await tester.pumpAndSettle();
    },
  ),
];
