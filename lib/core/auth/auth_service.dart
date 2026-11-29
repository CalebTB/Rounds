import 'signed_in_person.dart';

/// The one way a feature reaches sign-in: who is signed in, and signing
/// out. The ways in sit behind their own interfaces: `EmailCodeSignIn`
/// for everyone, and `SignInAs` for the test people in development and
/// profile builds.
abstract interface class AuthService {
  /// Who is signed in now, or null.
  SignedInPerson? get current;

  /// Emits on every sign-in and sign-out.
  Stream<SignedInPerson?> get changes;

  /// Whether nobody is signed in because the last session lapsed: it ended
  /// without [signOut] being called (a refresh Supabase refused, because
  /// the session was revoked or the account deleted, or a stored session
  /// that couldn't be restored at a cold start). False while someone is
  /// signed in, after [signOut], and before anyone has signed in.
  ///
  /// The router shows "You've been signed out" (`MvpSysSignedOut`) for a
  /// lapse, and Welcome for a sign-out the person chose (decision 6).
  bool get lapsed;

  /// Emits [lapsed] each time it changes. A lapse emits here before
  /// [changes] emits its null, and a sign-in emits on [changes] before it
  /// emits false here, so nobody signed in and not lapsed is never seen in
  /// between.
  Stream<bool> get lapsedChanges;

  Future<void> signOut();
}
