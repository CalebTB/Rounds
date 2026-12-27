import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The icon the phone shows for the app on its Home Screen, and the way
/// to swap it for one of the others built into the app (plus-2 Part B).
///
/// An icon is named as the phone knows it: the name of its icon file in
/// the app, or null for the one every phone starts with.
abstract interface class PhoneAppIcon {
  /// Whether this phone can swap the icon at all. Only an iPhone can
  /// (Android keeps its icon in 2.0).
  Future<bool> canChange();

  /// The icon on now: null for the one every phone starts with.
  Future<String?> current();

  /// Swaps to [name], or back to the first one with null. The phone shows
  /// its own message each time. Throws [PhoneAppIconRefused] when the
  /// phone won't.
  Future<void> change(String? name);
}

/// The phone wouldn't swap the icon.
class PhoneAppIconRefused implements Exception {
  const PhoneAppIconRefused();
}

/// The iPhone's icon, over a method channel (`ios/Runner/AppDelegate.swift`).
/// Anywhere else, as on Android or in tests, the icon can't be changed.
class NativePhoneAppIcon implements PhoneAppIcon {
  const NativePhoneAppIcon();

  static const _channel = MethodChannel('rounds/app_icon');

  @override
  Future<bool> canChange() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      return await _channel.invokeMethod<bool>('canChange') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String?> current() async {
    try {
      return await _channel.invokeMethod<String>('current');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<void> change(String? name) async {
    try {
      await _channel.invokeMethod<void>('change', {'name': name});
    } on MissingPluginException {
      throw const PhoneAppIconRefused();
    } on PlatformException catch (error) {
      debugPrint('The app icon stayed: $error');
      throw const PhoneAppIconRefused();
    }
  }
}

final phoneAppIconProvider = Provider<PhoneAppIcon>(
  (ref) => const NativePhoneAppIcon(),
);
