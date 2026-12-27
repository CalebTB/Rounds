import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'chat_emoji_keyboard.dart';
import 'chat_emoji_picker.dart';

/// The phone's own emoji keyboard or picker, over the `rounds/emoji_keyboard`
/// channel to the phone's own side.
///
/// - iPhone (`ios/Runner/EmojiKeyboard.swift`): Flutter's own text field
///   can't ask for the emoji keyboard, so a hidden text field there does.
///   `open` shows it, `close` puts it away, and each thing typed comes
///   back as `text`. Flutter's measure of the keyboard
///   (`MediaQuery.viewInsets`) follows it like any other.
/// - Android (`EmojiPicker.kt`): Google's emoji picker is a view the hold
///   menu draws (`ChatEmojiPicker`), and each emoji picked comes back as
///   `text`. `open` and `close` have nothing to do.
///
/// On any other platform there is no such channel, and nothing is ever
/// typed.
class ChannelEmojiKeyboard implements EmojiKeyboard {
  ChannelEmojiKeyboard() {
    _channel.setMethodCallHandler(_heard);
  }

  static const _channel = MethodChannel('rounds/emoji_keyboard');
  static const _text = 'text';

  final _typed = StreamController<String>.broadcast();

  @override
  Widget? get picker => defaultTargetPlatform == TargetPlatform.android
      ? const ChatEmojiPicker()
      : null;

  @override
  Stream<String> get typed => _typed.stream;

  @override
  Future<void> open() => _ask('open');

  @override
  Future<void> close() => _ask('close');

  /// Best effort: a phone that can't open it shows the six and no
  /// keyboard, and a tap outside closes the menu as always.
  Future<void> _ask(String method) async {
    try {
      await _channel.invokeMethod<void>(method);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  Future<void> _heard(MethodCall call) async {
    if (call.method != _text) return;
    final said = call.arguments;
    final text = said is Map ? said[_text] : null;
    if (text is String && text.isNotEmpty) _typed.add(text);
  }
}
