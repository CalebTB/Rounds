// What limits-1 Part B's tests share: the boards' Friendsgiving chat in a
// group with Rounds+, the phone's emoji keyboard on a fake, and finders
// for the hold row's seventh spot.
import 'package:flutter_test/flutter_test.dart';
import 'package:rounds/features/chat/chat_emoji_keyboard.dart';
import 'package:rounds/features/chat/chat_emoji_spot.dart';
import 'package:rounds/features/chat/chat_message.dart';
import 'package:rounds/features/chat/chat_reaction_art.dart';
import 'package:rounds/features/chat/chat_reaction_row.dart';

import '../../support/fake_emoji_keyboard.dart';
import '../../support/fake_group_limits_repository.dart';
import 'chat_hold_kit.dart';
import 'chat_test_kit.dart';

/// The emoji the boards give: Sam's pie.
const pie = EmojiReaction('🥧');

/// [world]'s emoji keyboard is [keyboard] from here on.
void useKeyboard(ChatWorld world, FakeEmojiKeyboard keyboard) =>
    world.overrides = [
      ...world.overrides,
      emojiKeyboardProvider.overrideWithValue(keyboard),
    ];

/// Friendsgiving's chat with Sam signed in, in a group with Rounds+
/// unless [plus] is false, and the emoji keyboard on [keyboard].
HoldWorld emojiWorld(FakeEmojiKeyboard keyboard, {bool plus = true}) {
  final hold = HoldWorld();
  if (plus) hold.world.groupLimits.limits = fakePlusGroupLimits;
  useKeyboard(hold.world, keyboard);
  return hold;
}

/// The hold row's seventh spot: the way to any emoji.
Finder get emojiSpot => find.descendant(
  of: find.byType(ChatReactionRow),
  matching: find.byType(ChatEmojiSpot),
);

/// Whether the seventh spot is open, waiting for an emoji.
bool spotIsOpen(WidgetTester tester) =>
    tester.widget<ChatEmojiSpot>(emojiSpot).open;

/// Every emoji the hold row draws: yours, lit in the seventh spot.
Finder get emojiInRow => find.descendant(
  of: find.byType(ChatReactionRow),
  matching: find.byType(ChatEmojiArt),
);

/// The phone's keyboard stands [height] tall, as the phone tells Flutter.
void raiseKeyboard(WidgetTester tester, double height) {
  tester.view.viewInsets = FakeViewPadding(
    bottom: height * tester.view.devicePixelRatio,
  );
  addTearDown(tester.view.resetViewInsets);
}
