/// How revoking Apple's token for the signed-in person ended.
enum AppleRevokeOutcome {
  /// They didn't sign in with Apple, so there was nothing to revoke and
  /// Apple's sheet never showed.
  notApple,

  /// They closed Apple's sheet: nothing was asked of the server.
  cancelled,

  /// Apple took the token back.
  revoked,

  /// Apple's sheet, the server or Apple couldn't do it.
  failed,
}

/// Revokes the Sign in with Apple token of whoever is signed in, before
/// their account is deleted (App Review Guideline 5.1.1(v)). Behind an
/// interface so tests can stand in for Apple and the server.
abstract interface class AppleRevoke {
  /// For an Apple account, shows Apple's own sheet for a fresh code and
  /// asks the server to revoke the token; otherwise does nothing.
  Future<AppleRevokeOutcome> revokeIfApple();
}
