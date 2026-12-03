import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'auth_service.dart';
import 'signed_in_person.dart';

/// Who is signed in on Supabase Auth, how the last session ended, and
/// signing out. The real sign-in builds its ways in on top.
///
/// It listens to Supabase's auth changes once, from the moment it's made.
/// That stream replays every change since the app started, so a lapse that
/// came before this was made (a cold start whose stored session Supabase
/// refused) is still heard. What Supabase emits (gotrue 2.27):
/// - [signOut]: `signedOut`, with `SignOutReason.userInitiated`;
/// - a refresh Supabase refuses (revoked session, deleted account, expired
///   refresh token): `signedOut`, with `SignOutReason.sessionExpired`;
/// - a stored session that can't be read at a cold start: `signedOut`, with
///   `SignOutReason.sessionMissing`, then `initialSession` with none;
/// - a refresh that gets no answer (offline): an error on the stream, and
///   the session stays. That isn't a sign-out; it's passed on as an error,
///   as before.
abstract class SupabaseAuthBase implements AuthService {
  SupabaseAuthBase(this.client) : _last = _person(client.currentUser) {
    _heard = client.onAuthStateChange.listen(
      _hear,
      onError: _changes.addError,
    );
  }

  final GoTrueClient client;

  late final StreamSubscription<AuthState> _heard;

  // Synchronous, so each change has reached every listener before the
  // next is sent: that is what keeps a lapse ahead of its null.
  final _changes = StreamController<SignedInPerson?>.broadcast(sync: true);
  final _lapses = StreamController<bool>.broadcast(sync: true);

  SignedInPerson? _last;
  bool _lapsed = false;

  @override
  SignedInPerson? get current => _person(client.currentUser);

  @override
  Stream<SignedInPerson?> get changes => _changes.stream;

  @override
  bool get lapsed => _lapsed;

  @override
  Stream<bool> get lapsedChanges => _lapses.stream;

  @override
  Future<void> signOut() => client.signOut();

  /// Stops listening. The provider that makes this calls it.
  Future<void> dispose() async {
    await _heard.cancel();
    await _changes.close();
    await _lapses.close();
  }

  void _hear(AuthState state) {
    final person = _person(state.session?.user);
    if (person != null) {
      _emit(person);
      _setLapsed(false);
      return;
    }
    if (state.event == AuthChangeEvent.signedOut) {
      _setLapsed(state.signOutReason != SignOutReason.userInitiated);
    }
    _emit(null);
  }

  void _emit(SignedInPerson? person) {
    if (person == _last) return;
    _last = person;
    _changes.add(person);
  }

  void _setLapsed(bool lapsed) {
    if (lapsed == _lapsed) return;
    _lapsed = lapsed;
    _lapses.add(lapsed);
  }

  static SignedInPerson? _person(User? user) =>
      user == null ? null : SignedInPerson(id: user.id, email: user.email);
}
