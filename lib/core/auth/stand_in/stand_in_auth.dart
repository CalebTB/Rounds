import 'package:supabase_flutter/supabase_flutter.dart';

import 'sign_in_as.dart';
import 'test_people.dart';

/// The "Sign in as" way in, for development and profile builds only
/// (decision 11): a real Supabase session for one of the seven test people,
/// signed in with their shared password. Who is signed in, and signing
/// out, are the real sign-in's, on the same Supabase client.
class StandInAuth implements SignInAs {
  StandInAuth(this.client, {required this.password});

  final GoTrueClient client;

  /// From `TEST_PEOPLE_PASSWORD` at build time; see `AppConfig`.
  final String password;

  @override
  Future<void> signInAs(TestPerson person, {String? captchaToken}) async {
    if (password.isEmpty) {
      throw StateError(
        'TEST_PEOPLE_PASSWORD is not set. Add it to .env.json; '
        'supabase/seed.sql names the local one.',
      );
    }
    await client.signInWithPassword(
      email: person.email,
      password: password,
      captchaToken: captchaToken,
    );
  }
}
