import 'package:flutter/services.dart';

/// The emoji test's line to the phone's own side (limits-1 Part T): the
/// hidden text field that opens the iPhone's emoji keyboard
/// (`EmojiTest` in `ios/Runner/AppDelegate.swift`) and Google's picker on
/// Android (`EmojiTest.kt`).
///
/// The phone says what happened as it happens, each with how long after
/// the ask it was:
///
/// - `opened`: the keyboard was asked for, and which one came up (iPhone)
/// - `keyboard`: the keyboard is about to show or hide, and how tall
///   (iPhone)
/// - `mode`: the keyboard was switched to another one (iPhone)
/// - `text`: one thing the keyboard or the picker gave
/// - `picker`: the picker was drawn (Android)
class EmojiTestChannel {
  EmojiTestChannel() {
    _channel.setMethodCallHandler((call) async {
      final said = call.arguments;
      onEvent?.call(call.method, <String, Object?>{
        if (said is Map)
          for (final entry in said.entries) '${entry.key}': entry.value,
      });
      return null;
    });
  }

  static const MethodChannel _channel = MethodChannel('rounds/emoji_test');

  /// What the phone just said, by its name.
  void Function(String name, Map<String, Object?> said)? onEvent;

  /// The phone and its system, and on iPhone the keyboards turned on in
  /// Settings.
  Future<Map<String, Object?>> info() async {
    final said = await _channel.invokeMethod<Object?>('info');
    return <String, Object?>{
      if (said is Map)
        for (final entry in said.entries) '${entry.key}': entry.value,
    };
  }

  /// Opens the iPhone's keyboard the given way. Android does nothing: its
  /// picker is a view the screen draws.
  Future<void> open(String way) =>
      _channel.invokeMethod<void>('open', {'way': way});

  Future<void> close() => _channel.invokeMethod<void>('close');
}
