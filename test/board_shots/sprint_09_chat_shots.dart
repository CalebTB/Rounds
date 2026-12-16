// Sprint 9 · Event chat: Friendsgiving's chat as Sam reads it, with its
// menus (the hold menu since chat piece 1) and their sheets, muted, offline, a message not sent, after the
// event, and an empty chat.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_line.dart';
import 'package:rounds/features/chat/chat_repository.dart';
import 'package:rounds/features/events/event_start.dart';

import '../features/chat/chat_hold_kit.dart' show holdItem, holdOn, sheetButton;
import '../features/chat/chat_test_kit.dart'
    show ChatWorld, central, tapSend, type;
import '../support/app_harness.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart';

/// A friend's message and Sam's own, for the menus.
const _friends = 'anyone doing green beans?';
const _own = 'I can. Pick you up at 4:30.';

/// Friendsgiving's chat as the boards have it: Jordan's grey line and
/// message yesterday; today Alex asks for a ride, the chat is read at 11
/// and, unless [upToAsk], Sam has answered, then Riley, Jordan and Casey
/// write.
({ChatWorld world, String id}) _thread({bool upToAsk = false}) {
  final world = ChatWorld(sam);
  final id = world.friendsgiving();
  world.chat.addLine(
    id,
    ChatLineEdited(
      actorId: jordan.id,
      actorName: 'Jordan',
      time: true,
      place: false,
      start: StartsAt(central(11, 28, 17)),
    ),
    sentAt: central(11, 27, 18),
  );
  world.say(
    id,
    jordan,
    'Pushed it an hour so the turkey is done.',
    central(11, 27, 18, 5),
  );
  world.say(
    id,
    alex,
    'Can anyone give me a ride from the east side?',
    central(11, 28, 10, 52),
  );
  world.chat.readAt[id] = central(11, 28, 11);
  if (upToAsk) return (world: world, id: id);
  world.say(id, sam, _own, central(11, 28, 10, 58));
  world.say(
    id,
    riley,
    'Might be 15 minutes late. Save me a plate.',
    central(11, 28, 11, 31),
  );
  world.say(id, jordan, 'Always.', central(11, 28, 11, 33));
  world.say(id, casey, _friends, central(11, 28, 11, 40));
  return (world: world, id: id);
}

/// The boards' chat open, as [before] leaves its world. Chat piece 1's
/// shots open it too.
Future<ChatWorld> openBoardChat(
  WidgetTester tester, {
  bool upToAsk = false,
  void Function(ChatWorld world, String id)? before,
}) async {
  final (:world, :id) = _thread(upToAsk: upToAsk);
  before?.call(world, id);
  await world.open(tester, id);
  return world;
}

/// The chat with [words]' hold menu open and its [item] tapped, its sheet
/// up.
Future<void> _sheet(WidgetTester tester, String words, String item) async {
  await openBoardChat(tester);
  await holdOn(tester, words);
  await tester.tap(holdItem(item));
  await tester.pumpAndSettle();
}

/// Sam's answer sent up to Alex's question, then the box put away.
Future<void> _answer(WidgetTester tester) async {
  await type(tester, _own);
  await tapSend(tester);
  await still(tester);
}

final sprint09ChatShots = [
  BoardShot(board: 'MvpChat', dark: 'DarkChat', open: openBoardChat),
  BoardShot(
    board: 'MvpChatMenu',
    dark: 'DarkChatMenu',
    open: (tester) async {
      await openBoardChat(tester);
      await holdOn(tester, _friends);
    },
  ),
  BoardShot(
    board: 'MvpChatMenuOwn',
    dark: 'DarkChatMenuOwn',
    open: (tester) async {
      await openBoardChat(tester);
      await holdOn(tester, _own);
    },
  ),
  BoardShot(
    board: 'MvpChatDelete',
    dark: 'DarkChatDelete',
    open: (tester) => _sheet(tester, _own, strings.chatDelete),
  ),
  BoardShot(
    board: 'MvpChatReport',
    dark: 'DarkChatReport',
    open: (tester) => _sheet(tester, _friends, strings.chatReport),
  ),
  BoardShot(
    board: 'MvpChatReported',
    dark: 'DarkChatReported',
    open: (tester) async {
      await _sheet(tester, _friends, strings.chatReport);
      await tester.tap(sheetButton(strings.chatReportConfirm));
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'MvpChatMuted',
    dark: 'DarkChatMuted',
    open: (tester) =>
        openBoardChat(tester, before: (world, id) => world.chat.muted.add(id)),
  ),
  BoardShot(
    board: 'MvpChatOffline',
    dark: 'DarkChatOffline',
    open: (tester) async {
      final world = await openBoardChat(tester, upToAsk: true);
      world.serverFollowsConnection();
      world.online.online = false;
      await tester.pumpAndSettle();
      await _answer(tester);
    },
  ),
  BoardShot(
    board: 'MvpChatFailed',
    dark: 'DarkChatFailed',
    open: (tester) async {
      final world = await openBoardChat(tester, upToAsk: true);
      world.chat.sendFailure = const ChatFailure(ChatFailureKind.offline);
      await _answer(tester);
    },
  ),
  BoardShot(
    board: 'MvpChatAfter',
    dark: 'DarkChatAfter',
    open: (tester) => openBoardChat(
      tester,
      before: (world, id) => world.clock.current = central(11, 30, 12),
    ),
  ),
  BoardShot(
    board: 'MvpChatEmpty',
    dark: 'DarkChatEmpty',
    open: (tester) async {
      final world = ChatWorld(sam);
      await world.open(tester, world.friendsgiving(title: 'Game night'));
    },
  ),
];
