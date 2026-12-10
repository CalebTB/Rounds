import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show TargetPlatform, kReleaseMode;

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

  /// How long the app must have been in the background for coming back to
  /// play Motion 26 · Quick load-in. Under it the plum lifts with the fast
  /// crossfade (Dec 5).
  static const loadInAfter = Duration(minutes: 1);

  /// How long the app must have been in the background to open on Home
  /// in the same group, with any open sheet closed, rather than on the
  /// screen that was left (Caleb, Dec 7; `LongAway`). Under it the app
  /// comes back exactly where it was.
  static const homeAfter = Duration(minutes: 30);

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

  /// The Cloudflare Turnstile site key the sign-in fetches its CAPTCHA
  /// tokens with (Sprint 14.5), read at build time from
  /// TURNSTILE_SITE_KEY. A site key is public; its secret goes in Supabase
  /// Auth's settings, never here. Empty when it isn't set: then sign-in
  /// sends no token (`NoCaptchaTokens`), as development and local builds
  /// do.
  static const turnstileSiteKey = String.fromEnvironment('TURNSTILE_SITE_KEY');

  /// The app's number on the App Store, the digits of
  /// `apps.apple.com/app/id<number>`, which Update required opens on an
  /// iPhone (Sprint 15). Read at build time from APP_STORE_ID (Caleb,
  /// Dec 6): it exists only once the app is listed. It isn't a secret.
  static const appStoreId = String.fromEnvironment('APP_STORE_ID');

  /// The Android app's id, as `android/app/build.gradle.kts` sets
  /// `applicationId`: Google Play's page for the app is named by it, which
  /// Update required opens on Android (Sprint 15). Change both together.
  static const androidApplicationId = 'com.calebbyers.rounds';

  /// The Firebase project that carries pushes (Sprint 6, decision 6), read
  /// at build time like Supabase's settings, from the same .env.json:
  /// FIREBASE_API_KEY, FIREBASE_PROJECT_ID, FIREBASE_MESSAGING_SENDER_ID,
  /// and the app id of each phone, FIREBASE_APP_ID_IOS and
  /// FIREBASE_APP_ID_ANDROID, with FIREBASE_IOS_BUNDLE_ID for iPhone. Each
  /// is in the Firebase console's project settings. None is a secret: a
  /// Firebase app's settings ship inside every app built with them.
  ///
  /// Until the project exists none is set, and the app runs without pushes
  /// (`NoPushMessages`).
  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
  );
  static const firebaseAppIdIos = String.fromEnvironment('FIREBASE_APP_ID_IOS');
  static const firebaseAppIdAndroid = String.fromEnvironment(
    'FIREBASE_APP_ID_ANDROID',
  );
  static const firebaseIosBundleId = String.fromEnvironment(
    'FIREBASE_IOS_BUNDLE_ID',
  );

  /// The settings Firebase starts with on [platform], or null when any of
  /// them is missing: then `main.dart` doesn't start Firebase.
  static FirebaseOptions? firebaseOptions(TargetPlatform platform) {
    final ios = platform == TargetPlatform.iOS;
    final appId = ios ? firebaseAppIdIos : firebaseAppIdAndroid;
    final shared = [
      firebaseApiKey,
      firebaseProjectId,
      firebaseMessagingSenderId,
      appId,
    ];
    if (shared.any((value) => value.isEmpty)) return null;
    if (ios && firebaseIosBundleId.isEmpty) return null;
    return FirebaseOptions(
      apiKey: firebaseApiKey,
      appId: appId,
      messagingSenderId: firebaseMessagingSenderId,
      projectId: firebaseProjectId,
      iosBundleId: ios ? firebaseIosBundleId : null,
    );
  }

  /// Which ways in the sign-in screens offer (Sprint 4, decision 2). A
  /// method stays off until it works, so nobody taps a dead button.
  static const emailSignInOn = true;
  static const appleSignInOn = true;
  static const googleSignInOn = false;

  /// The app's version as Settings' last line shows it ("Rounds 1.5"):
  /// pubspec's version name without its patch when that is 0.
  static const versionName = '1.5.1';

  /// Rounds' web address, such as `https://rounds.app`, with no slash at
  /// the end. Empty until the domain is bought (Sprint 11, decision 1):
  /// then Settings' Privacy policy and Terms are hidden, and the calendar
  /// feed is served from the Supabase function's own address.
  static const webBase = String.fromEnvironment('WEB_BASE');

  /// The terms of use on the domain; null with no domain. Welcome and the
  /// invite sheet link it as "Terms and Privacy Policy": its top links
  /// the privacy policy (Sprint 17.6).
  static Uri? get termsPage =>
      webBase.isEmpty ? null : Uri.parse('$webBase/terms');

  /// The privacy policy, its own page on the domain since Sprint 17.6
  /// (Caleb, Dec 10: Google asks for a page plainly titled as one); null
  /// with no domain.
  static Uri? get privacyPage =>
      webBase.isEmpty ? null : Uri.parse('$webBase/privacy');

  /// The app's own link scheme (Sprint 13, decision 5): `rounds://join/<code>`
  /// opens an invite and `rounds://auth` is the email link's way back,
  /// until the domain is set. iOS's Info.plist and Android's manifest
  /// register the same word.
  static const linkScheme = 'rounds';

  /// Where the sign-in email's link sends the person back to the app: the
  /// domain's `/auth` once it is set, the app's own scheme until then. The
  /// Supabase project lists both among its redirect addresses.
  static String get emailRedirect =>
      webBase.isEmpty ? '$linkScheme://auth' : '$webBase/auth';

  /// Where the calendar feed's links point: `<base>/<token>.ics`.
  static String get calendarFeedBase =>
      webBase.isEmpty ? '$supabaseUrl/functions/v1/ics' : '$webBase/ics';

  /// The address Help and contact writes to (Sprint 11, decision 8):
  /// Rounds' Google Workspace inbox, set up on Dec 6 (Sprint 15). Settings
  /// hides the row if this is ever empty.
  static const helpEmail = 'help@roundsapp.net';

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
