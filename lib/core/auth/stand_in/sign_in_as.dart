import 'test_people.dart';

/// Signing in as a test person. Only the "Sign in as" screen uses it, and
/// only in development builds.
abstract interface class SignInAs {
  Future<void> signInAs(TestPerson person);
}
