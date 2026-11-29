import 'package:flutter/foundation.dart' show kReleaseMode;

/// The app's fixed settings. The app name is written here and nowhere else
/// in the code.
///
/// The Supabase address and publishable key come in at build time:
///   flutter run --dart-define-from-file=.env.json
/// where .env.json (git-ignored) holds SUPABASE_URL and
/// SUPABASE_PUBLISHABLE_KEY. `supabase status` prints both for the local
/// stack. Never put the secret or service-role key here: it bypasses
/// row-level security.
abstract final class AppConfig {
  /// The product name, as people read it in a sentence.
  static const appName = 'Rounds';

  /// The wordmark, always lowercase.
  static const wordmark = 'rounds';

  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');

  static const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );

  /// The seven test people's shared password, for the "Sign in as" list in
  /// development and profile builds only (Sprint 4, decision 11). Also in
  /// .env.json; `supabase/seed.sql` names the local stack's.
  ///
  /// Always empty in a release build, even one built with the setting, so
  /// the password can't ship to friends.
  static const testPeoplePassword = kReleaseMode
      ? ''
      : String.fromEnvironment('TEST_PEOPLE_PASSWORD');

  /// The one address that signs in with a password in place of an emailed
  /// code: Apple's reviewer's (Sprint 4, decision 10). Read at build time
  /// from REVIEWER_EMAIL, and empty, so nobody has a password, when it
  /// isn't set. The password itself is never in the app or the repo: Caleb
  /// gives it to Apple in the review notes.
  static const reviewerEmail = String.fromEnvironment('REVIEWER_EMAIL');

  /// Which ways in the sign-in screens offer (Sprint 4, decision 2). A
  /// method stays off until it works, so nobody taps a dead button.
  static const emailSignInOn = true;
  static const appleSignInOn = false;
  static const googleSignInOn = false;

  /// Stops the app early, with the fix, when the Supabase settings are missing.
  static void checkSupabaseSettings() {
    if (supabaseUrl.isEmpty || supabasePublishableKey.isEmpty) {
      throw StateError(
        'SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY are not set. '
        'Run with --dart-define-from-file=.env.json.',
      );
    }
  }
}
