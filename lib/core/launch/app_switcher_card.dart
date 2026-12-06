import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The plum logo card the phone shows for Rounds in the app switcher
/// (Motion 26; Dec 5). Flutter stops drawing once the app is in the
/// background, so on iPhone the card is the phone's own view, put up as
/// the app leaves; the app lifts it once its own plum is on screen.
abstract interface class AppSwitcherCard {
  /// Takes the phone's card down: the app's own plum covers the screen.
  Future<void> lift();
}

/// The iPhone card, over a method channel (`ios/Runner/AppDelegate.swift`).
/// Where there is none, as on Android or in tests, lifting does nothing.
class NativeAppSwitcherCard implements AppSwitcherCard {
  const NativeAppSwitcherCard();

  static const _channel = MethodChannel('rounds/app_switcher_card');

  @override
  Future<void> lift() async {
    try {
      await _channel.invokeMethod<void>('lift');
    } on MissingPluginException {
      // No card on this phone.
    } on PlatformException catch (error) {
      debugPrint('The app switcher card stayed: $error');
    }
  }
}

final appSwitcherCardProvider = Provider<AppSwitcherCard>(
  (ref) => const NativeAppSwitcherCard(),
);
