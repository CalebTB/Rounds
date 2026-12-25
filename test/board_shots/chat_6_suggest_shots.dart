// Chat piece 6 · Suggestions: Friendsgiving's chat as Sam sends a plan
// (V2ChatSuggest, "I'll bring …"; V2ChatSuggestMore, two suggestions), the
// chips risen under Sam's message on Sam's phone. Pieces 4's forms stand
// in as built (`FakeSuggestStarts`), so the shots stay the same once
// they are.
import 'package:flutter_test/flutter_test.dart';

import '../features/chat/chat_test_kit.dart' show ChatWorld, central;
import '../features/chat_suggest/suggest_kit.dart';
import 'board_shot.dart';
import 'board_world.dart';
import 'sprint_02_events_shots.dart' show still;

/// The boards' chat: Jordan asks about snacks at 11:40, then Sam sends
/// [words] at 11:42, and the chips rise.
Future<void> _sent(WidgetTester tester, String words) async {
  final world = ChatWorld(sam);
  final id = friendsgivingWithBring(world);
  world.say(
    id,
    jordan,
    'Turkey’s handled. Who’s doing snacks?',
    central(11, 28, 11, 40),
  );
  world.chat.readAt[id] = central(11, 28, 11, 41);
  world.clock.current = central(11, 28, 11, 42);
  await openWithStarts(tester, world, id, FakeSuggestStarts());
  await send(tester, world, words);
  await still(tester);
}

final chat6SuggestShots = [
  BoardShot(
    board: 'V2ChatSuggest',
    dark: 'DarkV2ChatSuggest',
    open: (tester) => _sent(tester, 'I’ll bring chips'),
  ),
  BoardShot(
    board: 'V2ChatSuggestMore',
    dark: 'DarkV2ChatSuggestMore',
    open: (tester) =>
        _sent(tester, 'Grabbed ice and drinks, \$40. I’ll bring chips too'),
  ),
];
