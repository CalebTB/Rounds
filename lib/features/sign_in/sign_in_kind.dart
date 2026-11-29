/// Which way into the email screen the person came: one screen with two
/// headings, as the boards draw it.
enum SignInKind {
  /// Continue with email: "What's your email?" (MvpEmail).
  signIn,

  /// Log in: "Welcome back" (MvpLogin).
  logIn,
}
