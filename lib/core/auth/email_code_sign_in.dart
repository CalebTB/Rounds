/// Signing in by email: what the Sign in and Check your email screens
/// call. Who is signed in, and signing out, stay with
/// `AuthService`; a sign-in that lands reaches the app through its
/// `changes`, so the router moves on by itself.
///
/// Every method throws a `SignInFailure` when it doesn't work.
///
/// The email carries a link beside the code (decision 1). Its button links
/// straight to `AppConfig.emailRedirect` with the email's token hash
/// (decision 28), so it opens the app from any mail app; the app hands the
/// hash to [signInWithLink], and the session reaches the router through
/// `AuthService.changes`, so Check your email moves on without a code
/// typed. The link and the code are one sign-in: using either spends both.
abstract interface class EmailCodeSignIn {
  /// Emails a link and a 6-digit code to [email], making the account if
  /// it's new.
  ///
  /// [captchaToken] is a fresh one from `CaptchaTokens`, or null when there
  /// is none; Auth asks for it only once CAPTCHA is switched on.
  ///
  /// Throws a `SignInFailure`: invalidEmail, resendTooSoon (with its wait),
  /// tooManyTries (with its wait), offline or other.
  Future<void> sendCode(String email, {String? captchaToken});

  /// Signs in with the [code] last sent to [email].
  ///
  /// Throws a `SignInFailure`: wrongCode, expiredCode, tooManyTries (with
  /// its wait), offline or other.
  Future<void> verifyCode(String email, String code);

  /// Signs in with the token hash from the email's link
  /// (`SignInLinks.tokenHashIn`). Works on any phone, not only the one that
  /// asked.
  ///
  /// Throws a `SignInFailure`: expiredCode (the link is past its 10 minutes,
  /// was used, or its code was), tooManyTries (with its wait), offline or
  /// other.
  Future<void> signInWithLink(String tokenHash);

  /// Whether [email] signs in with a password in place of a code: true for
  /// Apple's reviewer's address alone (decision 10), and for nobody when
  /// the app config names none. The Sign in screen asks this before it
  /// sends a code, and shows a password field when it's true.
  bool usesPassword(String email);

  /// Signs in the reviewer's [email] with [password]. Only for an address
  /// [usesPassword] is true for; any other is an error in the app.
  /// [captchaToken] is as [sendCode]'s.
  ///
  /// Throws a `SignInFailure`: wrongPassword, tooManyTries (with its wait),
  /// offline or other.
  Future<void> signInWithPassword(
    String email,
    String password, {
    String? captchaToken,
  });
}
