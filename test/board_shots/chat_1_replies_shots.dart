// Chat piece 1 · Replies, mentions and the pill: Friendsgiving's chat as Sam
// reads it (the boards' chat from Sprint 9's shots), replying to Casey's
// question, with replies in the thread, a reply whose original was
// deleted, the @ list open, and new messages landing below while Sam reads
// further up.
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/events/rsvp_response.dart';

import '../features/chat/chat_hold_kit.dart' show holdItem, holdOn;
import '../features/chat/chat_test_kit.dart' show ChatWorld, central, type;
import '../features/chat/chat_thread_kit.dart' show threadPosition;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart' show still;
import 'sprint_09_chat_shots.dart' show openBoardChat;

/// The boards' messages a reply answers.
const _own = 'I can. Pick you up at 4:30.';
const _beans = 'anyone doing green beans?';

String _idOf(ChatWorld world, String eventId, String body) =>
    world.chat.messagesIn(eventId).lastWhere((m) => m.body == body).id;

/// V2ChatReply's replies: Sam answers Casey's question, and Alex answers
/// Sam's offer of a ride.
void _replies(ChatWorld world, String eventId) {
  world.chat.addText(
    eventId,
    authorId: sam.id,
    body: 'I’ll bring them!',
    sentAt: central(11, 28, 11, 42),
    replyToId: _idOf(world, eventId, _beans),
  );
  world.chat.addText(
    eventId,
    authorId: alex.id,
    body: 'Thank you. I’ll be out front.',
    sentAt: central(11, 28, 11, 44),
    replyToId: _idOf(world, eventId, _own),
  );
}

/// V2ChatReplyGone: Sam's reply to a message of Alex's that was deleted.
void _replyToGone(ChatWorld world, String eventId) {
  world.chat.addMessage(
    ChatMessage(
      id: 'reply-to-gone',
      room: ChatRoom.event(eventId),
      authorId: sam.id,
      kind: ChatMessageKind.text,
      body: 'Ha, no worries. I’ll leave at 4:30 either way.',
      clientId: 'client-gone',
      sentAt: central(11, 28, 11, 45).toUtc(),
      quotedId: 'deleted-message',
    ),
  );
}

/// V2ChatMention: Jordan names Riley, and everyone but Sam has answered.
void _mention(ChatWorld world, String eventId) {
  world.chat.addText(
    eventId,
    authorId: jordan.id,
    body: '@Riley I saved you the corner seat.',
    sentAt: central(11, 28, 11, 45),
    mentions: [riley.id],
  );
  for (final person in [casey, riley, alex]) {
    world.events.putAnswer(eventId, person.id, RsvpResponse.going);
  }
}

/// V2ChatNewBelow: a longer yesterday, so the thread scrolls up.
void _longer(ChatWorld world, String eventId) {
  for (final (minute, person, words) in [
    (20, sam, 'Works for me. Bringing the folding chairs.'),
    (31, taylor, 'I’ll grab ice on the way.'),
    (40, sam, 'Perfect. See everyone at 5.'),
    (62, alex, 'Is there parking on the street?'),
    (70, jordan, 'Plenty after 4.'),
  ]) {
    world.say(
      eventId,
      person,
      words,
      central(11, 27, 18 + minute ~/ 60, minute % 60),
    );
  }
}

final chat1RepliesShots = [
  BoardShot(
    board: 'V2ChatReplying',
    dark: 'DarkV2ChatReplying',
    open: (tester) async {
      await openBoardChat(tester);
      await holdOn(tester, _beans);
      await tester.tap(holdItem(strings.chatReply));
      await tester.pumpAndSettle();
      await type(tester, 'I’ll bring them!');
      await still(tester);
    },
  ),
  BoardShot(
    board: 'V2ChatReply',
    dark: 'DarkV2ChatReply',
    open: (tester) => openBoardChat(tester, before: _replies),
  ),
  BoardShot(
    board: 'V2ChatReplyGone',
    dark: 'DarkV2ChatReplyGone',
    open: (tester) => openBoardChat(tester, before: _replyToGone),
  ),
  BoardShot(
    board: 'V2ChatMention',
    dark: 'DarkV2ChatMention',
    open: (tester) async {
      await openBoardChat(tester, before: _mention);
      await type(tester, 'Thanks @');
      await still(tester);
    },
  ),
  BoardShot(
    board: 'V2ChatNewBelow',
    dark: 'DarkV2ChatNewBelow',
    open: (tester) async {
      final world = await openBoardChat(tester, before: _longer);
      final eventId = world.chat
          .messagesIn('friendsgiving')
          .first
          .room
          .eventId!;
      final position = threadPosition(tester);
      position.jumpTo(position.maxScrollExtent);
      await tester.pumpAndSettle();
      for (final (minute, person, words) in [
        (46, riley, 'On my way now.'),
        (47, jordan, 'Door’s open.'),
        (48, casey, 'Parking is on the street.'),
      ]) {
        world.say(eventId, person, words, central(11, 28, 11, minute));
      }
      world.chat.announce(eventId);
      await tester.pumpAndSettle();
    },
  ),
];
