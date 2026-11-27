import 'dart:async';

import 'package:rounds/core/auth/auth_service.dart';
import 'package:rounds/core/auth/signed_in_person.dart';
import 'package:rounds/core/auth/stand_in/sign_in_as.dart';
import 'package:rounds/core/auth/stand_in/test_people.dart';

/// An [AuthService] the test drives. It says who is signed in, emits only
/// when the test calls [emit], and counts sign-outs without acting on
/// them, so a test can check the call and the app's answer separately.
class FakeAuth implements AuthService {
  FakeAuth.signedOut() : current = null;

  FakeAuth.signedInAs(TestPerson person)
    : current = SignedInPerson(id: person.id);

  @override
  SignedInPerson? current;

  final _changes = StreamController<SignedInPerson?>.broadcast();

  /// How many times something asked to sign out.
  int signOuts = 0;

  /// When set, each sign-out fails with it.
  Object? signOutError;

  @override
  Stream<SignedInPerson?> get changes => _changes.stream;

  /// What Supabase would emit once a sign-in or a sign-out lands.
  void emit(TestPerson? person) {
    current = person == null ? null : SignedInPerson(id: person.id);
    _changes.add(current);
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    final failure = signOutError;
    if (failure != null) throw failure;
  }
}

/// A [SignInAs] that records who was picked. While [hold] is set each
/// sign-in waits on it; with [error] set each sign-in fails with it.
class FakeSignInAs implements SignInAs {
  final picked = <TestPerson>[];
  Completer<void>? hold;
  Object? error;

  @override
  Future<void> signInAs(TestPerson person) async {
    picked.add(person);
    final waiting = hold;
    if (waiting != null) await waiting.future;
    final failure = error;
    if (failure != null) throw failure;
  }
}
