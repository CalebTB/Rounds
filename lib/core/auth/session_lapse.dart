import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_providers.dart';

/// Whether the router shows "You've been signed out" (`MvpSysSignedOut`):
/// nobody is signed in, and the last session lapsed rather than being
/// signed out of (decision 6). A sign-out the person chose is false, and
/// goes to Welcome.
///
/// It follows [currentPersonProvider], so it is never true while someone
/// is signed in, and never false in between a lapse and the sign-out it
/// brings. A lapse with nobody signed in already (a cold start whose
/// stored session couldn't be read) comes from `AuthService.lapsedChanges`.
/// The router follows it through [sessionStateProvider].
class SessionLapse extends Notifier<bool> {
  @override
  bool build() {
    final auth = ref.watch(authServiceProvider);
    final nobody = ref.watch(currentPersonProvider) == null;
    // Only a lapse is taken from here. Its end, a sign-in, comes through
    // the person, so the screen doesn't change before the sign-in lands.
    final heard = auth.lapsedChanges.listen((lapsed) {
      if (lapsed && ref.read(currentPersonProvider) == null) state = true;
    });
    ref.onDispose(heard.cancel);
    return nobody && auth.lapsed;
  }

  /// Sign in again was tapped: the signed-out screen is done with, until
  /// the next lapse.
  void acknowledge() => state = false;
}

final sessionLapseProvider = NotifierProvider<SessionLapse, bool>(
  SessionLapse.new,
);

/// Where the session stands, as one value for the router to follow.
enum SessionState {
  signedIn,

  /// Nobody is signed in, by their own choice or because nobody has
  /// signed in yet: Welcome.
  signedOut,

  /// Nobody is signed in because the session lapsed: "You've been signed
  /// out".
  lapsed,
}

/// [currentPersonProvider] and [sessionLapseProvider] as one value. Follow
/// this, not the two apart: Riverpod tells each provider's listeners of a
/// change before the providers that depend on it are rebuilt, so the two
/// read side by side from a listener can be a change apart.
final sessionStateProvider = Provider<SessionState>((ref) {
  if (ref.watch(currentPersonProvider) != null) return SessionState.signedIn;
  return ref.watch(sessionLapseProvider)
      ? SessionState.lapsed
      : SessionState.signedOut;
});
