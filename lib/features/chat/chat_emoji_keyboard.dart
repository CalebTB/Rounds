import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'channel_emoji_keyboard.dart';

/// The phone's own way to pick any emoji, behind the hold menu's seventh
/// spot (limits-1, Builds 3): the iPhone's emoji keyboard, and Google's
/// emoji picker on Android. Rounds draws no emoji list of its own.
///
/// The hold menu opens it, hears what it gives ([typed]) and closes it. An
/// interface, so the menu never knows which phone it is on, and its tests
/// can stand in for both.
abstract interface class EmojiKeyboard {
  /// The picker Rounds draws itself, as a panel under the lifted message:
  /// Google's on Android, where it is a view (`ChatEmojiPicker`). Null on
  /// iPhone, whose keyboard is the phone's own and rises by itself.
  Widget? get picker;

  /// Each thing the keyboard or the picker gives while open, exactly as
  /// given and never kept: one emoji, or a letter when the keyboard was
  /// switched to letters. It never fails.
  Stream<String> get typed;

  /// Opens the iPhone's keyboard on emoji. Nothing to do on Android: the
  /// picker shows once its panel is drawn.
  Future<void> open();

  /// Puts the iPhone's keyboard away. Nothing happens when it isn't open.
  Future<void> close();
}

final emojiKeyboardProvider = Provider<EmojiKeyboard>(
  (ref) => ChannelEmojiKeyboard(),
);
