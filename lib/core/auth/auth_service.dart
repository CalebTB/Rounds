import 'signed_in_person.dart';

/// The one way a feature reaches sign-in.
///
/// Until Sprint 4 the stand-in in `stand_in/` sits behind it. Sprint 4 adds
/// the real sign-in behind the same interface, so no feature changes.
abstract interface class AuthService {
  /// Who is signed in now, or null.
  SignedInPerson? get current;

  /// Emits on every sign-in and sign-out.
  Stream<SignedInPerson?> get changes;

  Future<void> signOut();
}
