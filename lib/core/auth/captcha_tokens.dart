/// Where a sign-in gets the CAPTCHA token Supabase Auth asks for when
/// CAPTCHA is switched on (Sprint 14.5): sending a code, a resend, and the
/// reviewer's password sign-in. The token reaches Supabase only through
/// `EmailCodeSignIn` and `SignInAs`.
///
/// A token is single-use and lasts about five minutes, so each send asks
/// for a fresh one. Nothing shows on screen while it is fetched.
abstract interface class CaptchaTokens {
  /// A fresh token, or null when there is none to give: no site key set,
  /// or the challenge failed or took too long. A sign-in still tries
  /// without one; Auth refuses it only once CAPTCHA is switched on, and
  /// the screen's own send failure covers that.
  Future<String?> next();
}

/// The token source when the app config names no site key: development
/// and local builds, which sign in as they always have, with no token.
class NoCaptchaTokens implements CaptchaTokens {
  const NoCaptchaTokens();

  @override
  Future<String?> next() async => null;
}
