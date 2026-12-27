import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:rounds/features/chat/chat_emoji_keyboard.dart';

/// The phone's emoji keyboard or picker in memory (limits-1 Part B): a
/// test types what the phone would give with [type], and reads how often
/// it was opened and put away.
///
/// With no [picker] it stands in for an iPhone, whose keyboard rises by
/// itself; a test moves `tester.view.viewInsets` as the phone would. With
/// one it stands in for Android, where the hold menu draws the picker as
/// a panel.
class FakeEmojiKeyboard implements EmojiKeyboard {
  FakeEmojiKeyboard({this.picker});

  /// A stand-in for Google's picker, which a test can't draw.
  static const pickerKey = Key('fake emoji picker');

  /// An Android phone's: the menu draws a panel.
  FakeEmojiKeyboard.android() : picker = const SizedBox.expand(key: pickerKey);

  @override
  final Widget? picker;

  int opens = 0;
  int closes = 0;

  /// Whether it was opened and not yet put away.
  bool isOpen = false;

  final _typed = StreamController<String>.broadcast();

  @override
  Stream<String> get typed => _typed.stream;

  @override
  Future<void> open() async {
    opens++;
    isOpen = true;
  }

  @override
  Future<void> close() async {
    closes++;
    isOpen = false;
  }

  /// The keyboard gives [text], as one tap on it does.
  void type(String text) => _typed.add(text);
}
