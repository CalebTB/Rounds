/// Signing in by an emailed 6-digit code: what the Sign in and Check your
/// email screens call. Who is signed in, and signing out, stay with
/// `AuthService`; a sign-in that lands reaches the app through its
/// `changes`, so the router moves on by itself.
///
/// Every method throws a `SignInFailure` when it doesn't work.
///
/// Sprint 13 adds the link in the email (decision 1): Supabase opens the
/// app with it, and `supabase_flutter` signs in from it by itself. Nothing
/// here changes but the email's words and the address the link goes to.
abstract interface class EmailCodeSignIn {
  /// Emails a 6-digit code to [email], making the account if it's new.
  ///
  /// Throws a `SignInFailure`: invalidEmail, resendTooSoon (with its wait),
  /// tooManyTries (with its wait), offline or other.
  Future<void> sendCode(String email);

  /// Signs in with the [code] last sent to [email].
  ///
  /// Throws a `SignInFailure`: wrongCode, expiredCode, tooManyTries (with
  /// its wait), offline or other.
  Future<void> verifyCode(String email, String code);

  /// Whether [email] signs in with a password in place of a code: true for
  /// Apple's reviewer's address alone (decision 10), and for nobody when
  /// the app config names none. The Sign in screen asks this before it
  /// sends a code, and shows a password field when it's true.
  bool usesPassword(String email);

  /// Signs in the reviewer's [email] with [password]. Only for an address
  /// [usesPassword] is true for; any other is an error in the app.
  ///
  /// Throws a `SignInFailure`: wrongPassword, tooManyTries (with its wait),
  /// offline or other.
  Future<void> signInWithPassword(String email, String password);
}
