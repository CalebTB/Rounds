import 'test_people.dart';

/// Signing in as a test person. Only the "Sign in as" screen uses it, and
/// only in development builds.
abstract interface class SignInAs {
  /// [captchaToken] is a fresh one from `CaptchaTokens`, or null: the
  /// password sign-in is one Auth checks once CAPTCHA is switched on.
  Future<void> signInAs(TestPerson person, {String? captchaToken});
}
