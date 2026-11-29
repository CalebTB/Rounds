import '../auth/session_lapse.dart';
import 'app_routes.dart';

/// Where the router sends someone, given where their [session] stands.
/// Returns null to stay put.
///
/// - Lapsed: every place leads to "You've been signed out" (decision 6).
/// - Signed out: Welcome and what is pushed over it stay, and the rest
///   lead to Welcome. "Sign in as" leads to Welcome too when
///   [signInAsOffered] is false, as in a release build (decision 11).
/// - Signed in: the places before sign-in lead to [homePath], from where
///   the setup gate takes over, unless the sign-in is still [landing]:
///   Check your email showing its right code (Motion 4) before it goes.
String? authRedirect({
  required SessionState session,
  required String location,
  required String homePath,
  bool signInAsOffered = true,
  bool landing = false,
}) {
  final before = AppRoutes.beforeSignIn(location);
  switch (session) {
    case SessionState.lapsed:
      return location == AppRoutes.signedOut ? null : AppRoutes.signedOut;
    case SessionState.signedOut:
      final welcomes =
          before &&
          location != AppRoutes.signedOut &&
          (signInAsOffered || location != AppRoutes.signInAs);
      return welcomes ? null : AppRoutes.welcome;
    case SessionState.signedIn:
      return before && !landing ? homePath : null;
  }
}
