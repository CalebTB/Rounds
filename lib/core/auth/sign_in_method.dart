import '../config/app_config.dart';

/// A way to sign in (Sprint 4, decision 2). Email, by a 6-digit code, is
/// the only one built. Apple and Google hold their place, with no
/// implementation, until their sprint; each has a switch in [AppConfig],
/// off until it works.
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

  /// The methods switched on, in this order. The sign-in screens show a
  /// button for these and for nothing else.
  static List<SignInMethod> get offered => [
    for (final method in values)
      if (method.isOn) method,
  ];
}
