import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'signed_in_person.dart';

/// What every sign-in on Supabase Auth shares: who is signed in, the
/// changes, and signing out. The stand-in and, from Sprint 4, the real
/// sign-in differ only in how a person gets in.
abstract class SupabaseAuthBase implements AuthService {
  SupabaseAuthBase(this.client);

  final GoTrueClient client;

  @override
  SignedInPerson? get current => _person(client.currentUser);

  @override
  Stream<SignedInPerson?> get changes => client.onAuthStateChange
      .map((state) => _person(state.session?.user))
      .distinct();

  @override
  Future<void> signOut() => client.signOut();

  static SignedInPerson? _person(User? user) =>
      user == null ? null : SignedInPerson(id: user.id);
}
