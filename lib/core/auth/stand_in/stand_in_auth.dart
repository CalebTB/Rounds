import '../supabase_auth_base.dart';
import 'sign_in_as.dart';
import 'test_people.dart';

/// The stand-in for sign-in until Sprint 4: a real Supabase session for one
/// of the seven test people, signed in with their shared password.
class StandInAuth extends SupabaseAuthBase implements SignInAs {
  StandInAuth(super.client, {required this.password});

  /// From `TEST_PEOPLE_PASSWORD` at build time; see `AppConfig`.
  final String password;

  @override
  Future<void> signInAs(TestPerson person) async {
    if (password.isEmpty) {
      throw StateError(
        'TEST_PEOPLE_PASSWORD is not set. Add it to .env.json; '
        'supabase/seed.sql names the local one.',
      );
    }
    await client.signInWithPassword(email: person.email, password: password);
  }
}
