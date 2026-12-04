/// Sign in with Apple (Sprint 13): Welcome's third button and the invite
/// link's Make your account sheet. iPhone only (decision 2). A sign-in
/// that lands reaches the app through `AuthService.changes`, as email's
/// does, so the router moves on by itself.
abstract interface class AppleSignIn {
  /// Whether this phone offers it: an iPhone, with the method switched on
  /// in the app config.
  bool get available;

  /// Shows Apple's own sheet and signs in with what it returns, making the
  /// account the first time and returning to the same one after.
  ///
  /// Returns false, quietly, when the person closed Apple's sheet. Throws
  /// a `SignInFailure` (offline or other) when it doesn't work.
  Future<bool> signIn();
}
