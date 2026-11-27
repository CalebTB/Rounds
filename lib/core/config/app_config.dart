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
  /// development builds only. Also in .env.json; `supabase/seed.sql` names
  /// the local stack's. Sprint 4 removes it with the stand-in.
  static const testPeoplePassword = String.fromEnvironment(
    'TEST_PEOPLE_PASSWORD',
  );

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
