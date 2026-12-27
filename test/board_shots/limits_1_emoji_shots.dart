// limits-1 Part B · Any emoji: The Usuals' crew chat as Sam reads it, in a
// group with Rounds+. The hold menu with its seventh spot, on a friend's
// message and Sam's own; the spot open over the iPhone's keyboard and over
// Android's picker; the line about letters; emoji on the bubbles, Sam's in
// the row, and Who reacted.
//
// The test machine's font has no emoji, so each emoji is a box here: the
// goldens hold its place and size, and a phone shows how it looks. The
// phone's keyboard and Google's picker aren't Rounds' to draw: the iPhone
// shots leave the keyboard's room empty, and Android's shows the panel
// the picker stands on.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';
import 'package:rounds/features/chat/chat_message.dart';

import '../features/chat/chat_any_emoji_kit.dart';
import '../features/chat/chat_hold_kit.dart' show badgeOf, holdOn;
import '../features/chat/chat_test_kit.dart'
    show ChatWorld, alex, central, jordan, riley, sam;
import '../features/chat/crew_chat_kit.dart';
import '../support/fake_emoji_keyboard.dart';
import '../support/fake_group_limits_repository.dart';
import 'board_shot.dart';

final _casey = testPeople[4];
final _morgan = testPeople[5];
final _taylor = testPeople[6];

const _host = 'I’ll host if people want.';
const _lake = 'Lake day before it gets cold?';
const _pie = 'I’ll bring the pie.';
const _news = 'Best news all week.';

/// The iPhone's emoji keyboard and its letters, as tall as the boards
/// draw them (V2EmojiPick, V2EmojiLetters).
const _emojiKeyboard = 336.0;
const _letterKeyboard = 291.0;

/// The Usuals' crew chat as the boards have it, with Rounds+: Casey, Alex
/// and Sam on Tuesday, Sam's offer loved by three; today Riley, Morgan
/// and Jordan, who'll bring the pie. With [reacted], Sam gave that a pie
/// and answered "Best news all week.", and emoji sit on the bubbles
/// (V2EmojiReacted).
ChatWorld _thread(FakeEmojiKeyboard keyboard, {bool reacted = false}) {
  final world = ChatWorld(sam)..groupLimits.limits = fakePlusGroupLimits;
  useKeyboard(world, keyboard);
  world.clock.current = central(11, 28, 12, 45);
  world.sayInCrew(
    _casey,
    'Anyone watching the game Sunday?',
    central(11, 24, 19, 14),
  );
  world.sayInCrew(alex, 'Only if there are wings.', central(11, 24, 19, 20));
  final host = world.sayInCrew(sam, _host, central(11, 24, 19, 31));
  final lake = world.sayInCrew(riley, _lake, central(11, 28, 12, 22));
  final inForThat = world.sayInCrew(
    _morgan,
    'I’m in for that.',
    central(11, 28, 12, 40),
  );
  final pie = world.sayInCrew(jordan, _pie, central(11, 28, 12, 41));
  world.chat.readAt[world.crewChatKey] = central(11, 28, 12, 44);
  void give(ChatMessage message, ChatReaction reaction, List<TestPerson> by) {
    for (final person in by) {
      world.chat.addReaction(message.id, person.id, reaction);
    }
  }

  give(host, ChatReaction.love, [_casey, alex, jordan]);
  give(inForThat, ChatReaction.like, [_casey, riley]);
  if (!reacted) return world;
  final news = world.sayInCrew(sam, _news, central(11, 28, 12, 44));
  give(lake, ChatReaction.like, [jordan, alex, _morgan]);
  give(lake, const EmojiReaction('🏕️'), [_casey, _taylor]);
  give(lake, const EmojiReaction('🥶'), [riley]);
  give(pie, const EmojiReaction('🥧'), [sam]);
  give(news, ChatReaction.love, [jordan, alex]);
  give(news, const EmojiReaction('🙌'), [riley, _morgan]);
  give(news, const EmojiReaction('🎉'), [_casey]);
  give(news, const EmojiReaction('🔥'), [_taylor]);
  return world;
}

/// The hold menu on Jordan's message with its seventh spot open, over
/// [keyboard]; an iPhone's stands [tall].
Future<void> _picking(
  WidgetTester tester,
  FakeEmojiKeyboard keyboard, {
  double? tall,
}) async {
  await _thread(keyboard).openCrewChat(tester);
  await holdOn(tester, _pie);
  await tester.tap(emojiSpot);
  if (tall != null) raiseKeyboard(tester, tall);
  await tester.pumpAndSettle();
}

final limits1EmojiShots = [
  BoardShot(
    board: 'V2ReactMore',
    dark: 'DarkV2ReactMore',
    open: (tester) async {
      await _thread(FakeEmojiKeyboard()).openCrewChat(tester);
      await holdOn(tester, _pie);
    },
  ),
  BoardShot(
    board: 'V2ReactMoreOwn',
    dark: 'DarkV2ReactMoreOwn',
    open: (tester) async {
      await _thread(FakeEmojiKeyboard()).openCrewChat(tester);
      await holdOn(tester, _host);
    },
  ),
  BoardShot(
    board: 'V2EmojiPick',
    dark: 'DarkV2EmojiPick',
    open: (tester) =>
        _picking(tester, FakeEmojiKeyboard(), tall: _emojiKeyboard),
  ),
  BoardShot(
    board: 'V2EmojiPickDroid',
    dark: 'DarkV2EmojiPickDroid',
    open: (tester) => _picking(tester, FakeEmojiKeyboard.android()),
  ),
  BoardShot(
    board: 'V2EmojiLetters',
    dark: 'DarkV2EmojiLetters',
    open: (tester) async {
      final keyboard = FakeEmojiKeyboard();
      await _picking(tester, keyboard, tall: _letterKeyboard);
      keyboard.type('a');
      await tester.pumpAndSettle();
    },
  ),
  BoardShot(
    board: 'V2EmojiReacted',
    dark: 'DarkV2EmojiReacted',
    open: (tester) =>
        _thread(FakeEmojiKeyboard(), reacted: true).openCrewChat(tester),
  ),
  BoardShot(
    board: 'V2EmojiYours',
    dark: 'DarkV2EmojiYours',
    open: (tester) async {
      await _thread(FakeEmojiKeyboard(), reacted: true).openCrewChat(tester);
      await holdOn(tester, _pie);
    },
  ),
  BoardShot(
    board: 'V2EmojiWho',
    dark: 'DarkV2EmojiWho',
    open: (tester) async {
      await _thread(FakeEmojiKeyboard(), reacted: true).openCrewChat(tester);
      await tester.tap(badgeOf(_news, const EmojiReaction('🙌')));
      await tester.pumpAndSettle();
    },
  ),
];
