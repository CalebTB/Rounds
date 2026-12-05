import 'package:flutter/foundation.dart';

import '../config/app_config.dart';

/// A way to sign in (Sprint 4, decision 2): email, by a link or a 6-digit
/// code, and Sign in with Apple on an iPhone (Sprint 13). Google holds its
/// place, with no implementation, until its sprint. Each has a switch in
/// [AppConfig], off until it works.
enum SignInMethod {
  email,
  apple,
  google;

  /// Whether the app config has this method switched on.
  bool get isOn => switch (this) {
    SignInMethod.email => AppConfig.emailSignInOn,
    SignInMethod.apple => AppConfig.appleSignInOn,
    SignInMethod.google => AppConfig.googleSignInOn,
  };

  /// Whether a phone on [platform] offers this method: switched on, and
  /// for Apple, an iPhone (decision 2).
  bool isOfferedOn(TargetPlatform platform) =>
      isOn && (this != SignInMethod.apple || platform == TargetPlatform.iOS);

  /// The methods this phone offers, in this order. The sign-in screens
  /// show a button for these and for nothing else. Tests set
  /// `debugDefaultTargetPlatformOverride` to see another phone's.
  static List<SignInMethod> get offered => [
    for (final method in values)
      if (method.isOfferedOn(defaultTargetPlatform)) method,
  ];
}
